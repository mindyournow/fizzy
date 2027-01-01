module Api
  module V1
    class SystemUsersController < ActionController::API
      before_action :ensure_system_api_enabled
      before_action :authenticate_provisioning_token
      before_action :set_account

      # GET /api/v1/system_users/:account_id/identity
      def show_identity
        kaia_user = @account.users.joins(:identity)
          .find_by("identities.email_address LIKE ?", "kaia+%@mindyournow.com")

        if kaia_user
          render json: {
            id: kaia_user.id,
            name: kaia_user.name,
            email: kaia_user.identity.email_address,
            role: kaia_user.role
          }
        else
          head :not_found
        end
      end

      # PATCH /api/v1/system_users/:account_id/identity
      def update_identity
        kaia_user = @account.users.joins(:identity)
          .find_by("identities.email_address LIKE ?", "kaia+%@mindyournow.com")

        if kaia_user.nil?
          head :not_found
          return
        end

        kaia_user.update!(name: params[:name]) if params[:name].present?
        kaia_user.identity.update!(email_address: params[:email]) if params[:email].present?

        render json: {
          id: kaia_user.id,
          name: kaia_user.name,
          email: kaia_user.identity.email_address,
          role: kaia_user.role
        }
      end

      # POST /api/v1/system_users/:account_id/board_memberships
      def create_board_memberships
        kaia_user = @account.users.joins(:identity)
          .find_by("identities.email_address LIKE ?", "kaia+%@mindyournow.com")

        if kaia_user.nil?
          head :not_found
          return
        end

        boards = @account.boards
        added = 0

        boards.find_each do |board|
          unless board.users.exists?(kaia_user.id)
            board.accesses.create!(user: kaia_user)
            added += 1
          end
        end

        render json: {
          boards_total: boards.count,
          boards_added: added
        }, status: :created
      end

      private

        def ensure_system_api_enabled
          unless ENV["ALLOW_SYSTEM_API"] == "true"
            head :not_found
          end
        end

        def authenticate_provisioning_token
          expected = ENV["PROVISIONING_TOKEN"]
          provided = request.headers["Authorization"].to_s[/\ABearer (\S+)\z/i, 1]

          unless expected.present? && provided.present? && ActiveSupport::SecurityUtils.secure_compare(expected, provided)
            head :unauthorized
          end
        end

        def set_account
          @account = Account.find_by!(external_account_id: params[:account_id])
        rescue ActiveRecord::RecordNotFound
          head :not_found
        end
    end
  end
end
