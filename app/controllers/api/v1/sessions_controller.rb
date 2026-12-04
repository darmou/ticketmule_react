class Api::V1::SessionsController < Devise::SessionsController
  respond_to :json
  skip_before_action :require_no_authentication, only: :create, if: -> { request.format.json? }

  def show
    user = current_api_v1_user
    return head(:unauthorized) unless user

    render json: session_user(user)
  end

  def create
    user = User.where(username: user_params[:username]).first
    if user&.valid_password?(user_params[:password])
      sign_in(:api_v1_user, user)
      render json: session_user(user), status: :created
    else
      head(:unauthorized)
    end
  end

  def destroy
    if current_api_v1_user
      current_api_v1_user.regenerate_authentication_token
    end
    sign_out(:api_v1_user)
    reset_session
    head(:no_content)
  end



  def new
    token = request.headers["X-User-Token"]
    email = request.headers["X-User-Email"]
    @user = User.where(email: email, authentication_token: token).first
    user = (@user) ? @user : current_api_v1_user
    if (user)
      self.sign_in_and_redirect user, :event => :authentication
    else
      head(:unauthorized)
    end
  end

  private

  def session_user(user)
    user.as_json(only: [:email, :authentication_token, :username, :admin, :last_sign_in_at, :last_sign_in_ip, :id])
  end

  def user_params
    # It's mandatory to specify the nested attributes that should be whitelisted.
    # If you use `permit` with just the key that points to the nested attributes hash,
    # it will return an empty hash.
    params.require(:user).permit(:username, :password)
  end

end