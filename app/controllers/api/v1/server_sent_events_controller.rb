class Api::V1::ServerSentEventsController < ApplicationController
  include ActionController::Live

  POLL_INTERVAL = 2.seconds
  RESOURCES = { ticket: Ticket, user: User, contact: Contact }.freeze

  before_action :require_stream_login

  def watch
    response.headers['Content-Type'] = 'text/event-stream'
    response.headers['Cache-Control'] = 'no-cache, no-transform'
    response.headers['X-Accel-Buffering'] = 'no'
    # Prevent Rack::ETag from buffering the never-ending response.
    response.headers['Last-Modified'] = Time.current.httpdate
    sse = SSE.new(response.stream, retry: 3000)
    ActiveRecord::Base.connection_pool.release_connection
    previous = resource_versions
    sse.write({}, event: 'ready')

    loop do
      sleep POLL_INTERVAL
      current = resource_versions
      current.each do |resource, version|
        sse.write({ changed: true }, event: resource.to_s) if version != previous[resource]
      end
      previous = current
      response.stream.write(": heartbeat\n\n")
    end
  rescue ActionController::Live::ClientDisconnected, IOError => error
    logger.debug("SSE client disconnected: #{error.message}")
  ensure
    response.stream.close
  end

  private

  def require_stream_login
    head :unauthorized unless current_api_v1_user
  end

  def resource_versions
    ActiveRecord::Base.connection_pool.with_connection do
      ActiveRecord::Base.uncached do
        RESOURCES.transform_values do |model|
          model.pick(Arel.sql('COUNT(*)'), Arel.sql('MAX(updated_at)'), Arel.sql('MAX(id)'))
        end
      end
    end
  end
end