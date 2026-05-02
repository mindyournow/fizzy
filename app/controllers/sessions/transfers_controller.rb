class Sessions::TransfersController < ApplicationController
  disallow_account_scope
  require_unauthenticated_access

  def show
  end

  def update
    if identity = Identity.find_by_transfer_id(params[:id])
      start_new_session_for identity
      destination = safe_return_to || session_menu_path(script_name: nil)
      redirect_to destination
    else
      head :bad_request
    end
  end

  private
    def safe_return_to
      return nil unless params[:return_to].present?
      uri = URI.parse(params[:return_to])
      allowed = [ request.host, Current.account&.host ].compact
      uri.path if allowed.include?(uri.host) || uri.host.blank?
    rescue URI::InvalidURIError
      nil
    end
end
