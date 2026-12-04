class Api::V1::TicketsController < ApplicationController
  include Devise::Controllers::Helpers
  before_action :set_ticket, only: [:show, :update, :destroy]

  # GET /tickets
  def index
    if params[:search]
      filters = search_params.compact_blank
      title = filters.delete(:title)
      from = filters.delete(:created_at_gte)
      to = filters.delete(:created_at_lt)

      begin
        start_date = Date.iso8601(from) if from
        end_date = Date.iso8601(to) if to
      rescue Date::Error
        return json_response({ message: 'Filter dates must be valid dates in YYYY-MM-DD format.' }, :unprocessable_entity)
      end

      if start_date && end_date && start_date > end_date
        return json_response({ message: 'To date must be on or after From date.' }, :unprocessable_entity)
      end

      tickets = Ticket.where(filters)
      tickets = tickets.where(Ticket.arel_table[:title].matches("%#{title}%")) if title
      tickets = tickets.where('tickets.created_at >= ?', start_date.in_time_zone) if start_date
      tickets = tickets.where('tickets.created_at < ?', end_date.next_day.in_time_zone) if end_date
    else
      tickets = Ticket.all_relevant_tickets
    end


    @pagy, @tickets = pagy(:offset, tickets)

    ticket_records_with_associations =
        TicketSerializer.new(@tickets, { params: { :ticketlist => true } }).hash_for_collection[:data].map { | ticket |
      ticket[:attributes]
    }
    json_response({ data: ticket_records_with_associations,
                   pagy: @pagy.data_hash })
  end

  # POST /tickets
  def create
    @ticket = Ticket.create!(ticket_params)
    json_response(TicketSerializer.new(@ticket, { params: { :ticketlist => false, :user_id => @user.id } }).serializable_hash[:data][:attributes], :created)
  end

  # GET /tickets/:id
  def show
    begin
      @ticket = Ticket.find(params[:id])
    rescue ActiveRecord::RecordNotFound
      logger.error(":::Attempt to access invalid ticket_id => #{params[:id]}")
      head :not_found
    end
    respond_to do | format |
      format.json { json_response(TicketSerializer.new(@ticket, { params: { :ticketlist => false, :user_id => @user.id } }).serializable_hash[:data][:attributes]) }
      format.pdf do
        pdf = TicketPdf.new(@ticket)
            send_data pdf.render,
                  filename: "#{@ticket.id}.pdf",
                  type: "application/pdf",
                  disposition: "inline"
      end
    end

  end

  # PUT /tickets/:id
  def update
    @ticket.update(ticket_params)
    json_response(TicketSerializer.new(@ticket, { params: { :ticketlist => false, :user_id => @user.id } }), :ok)
  end

  # DELETE /tickets/:id
  def destroy
    @ticket.destroy
    json_response({}, :ok)
  end

  private

  def search_params
    params.fetch(:search, ActionController::Parameters.new).permit(
      :title, :group_id, :contact_id, :status_id, :priority_id, :time_type_id,
      :owned_by, :created_at_gte, :created_at_lt
    ).to_h.symbolize_keys
  end

  def json_obj(resource, type)
    json = resource.as_json(only: [:id, :last_last_updated_at])
    json[:type] = type
  end

  def ticket_params
    # whitelist ticket params
    params.require(:ticket).permit!
  end

  def set_ticket
    @ticket = Ticket.find(params[:id])
  end
end