module Api
  module V1
    class SessionTransfersController < ActionController::API
      before_action :check_sso_exchange_enabled
      before_action :authenticate_by_access_token

      def create
        render json: { transfer_id: @identity.transfer_id }, status: :created
      end

      private
        def check_sso_exchange_enabled
          unless ENV["ALLOW_SSO_EXCHANGE"] == "true"
            render json: { error: "SSO exchange not enabled" }, status: :not_found
          end
        end

        def authenticate_by_access_token
          token = request.headers["Authorization"]&.delete_prefix("Bearer ")
          @identity = Identity.find_by_permissable_access_token(token, method: request.method) if token.present?

          unless @identity
            render json: { error: "Unauthorized" }, status: :unauthorized
          end
        end
    end
  end
end
