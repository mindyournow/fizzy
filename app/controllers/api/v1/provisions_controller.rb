module Api
  module V1
    class ProvisionsController < ActionController::API
      before_action :authenticate_provisioning_token

      def create
        identity = Identity.find_or_create_by!(email_address: provision_params[:owner][:email])

        account = Account.create_with_owner(
          account: { name: provision_params[:account][:name] },
          owner: {
            identity: identity,
            name: provision_params[:owner][:name]
          }
        )

        owner_user = account.users.find_by(role: :owner)
        owner_token = owner_user.identity.access_tokens.create!(
          description: "MYN Auto-Provisioned",
          permission: :write
        )

        bot_token = nil
        if provision_params[:bot_user].present?
          bot_identity = Identity.find_or_create_by!(
            email_address: "kaia+#{account.external_account_id}@mindyournow.com"
          )

          bot_user = account.users.create!(
            identity: bot_identity,
            name: provision_params[:bot_user][:name] || "Kaia",
            role: :member
          )

          bot_token = bot_identity.access_tokens.create!(
            description: "Bot Access Token",
            permission: :write
          )
        end

        render json: {
          account_slug: account.external_account_id.to_s,
          owner_access_token: owner_token.token,
          bot_access_token: bot_token&.token
        }, status: :created
      end

      private
        def provision_params
          params.require(:provision).permit(
            account: [ :name ],
            owner: [ :email, :name ],
            bot_user: [ :name, :role ]
          )
        end

        def authenticate_provisioning_token
          expected = ENV["PROVISIONING_TOKEN"]
          provided = request.headers["Authorization"]&.delete_prefix("Bearer ")

          unless expected.present? && ActiveSupport::SecurityUtils.secure_compare(expected, provided.to_s)
            head :unauthorized
          end
        end
    end
  end
end
