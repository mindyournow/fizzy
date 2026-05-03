require "test_helper"

class Api::V1::SystemUsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @account = accounts(:one)
    @kaia_identity = Identity.create!(email_address: "kaia+#{@account.external_account_id}@mindyournow.com")
    @kaia_user = @account.users.create!(identity: @kaia_identity, name: "Kaia", role: :member)
  end

  test "show_identity returns 404 when ALLOW_SYSTEM_API is not set" do
    get identity_api_v1_system_user_path(@account.external_account_id)
    assert_response :not_found
  end

  test "show_identity returns kaia user when enabled" do
    with_system_api_enabled do
      get identity_api_v1_system_user_path(@account.external_account_id)
      assert_response :success
      body = JSON.parse(response.body)
      assert_equal @kaia_user.id, body["id"]
      assert_equal "Kaia", body["name"]
    end
  end

  test "update_identity updates name and email" do
    with_system_api_enabled do
      patch identity_api_v1_system_user_path(@account.external_account_id), params: {
        name: "Kaia Updated",
        email: "kaia-new@mindyournow.com"
      }
      assert_response :success
      body = JSON.parse(response.body)
      assert_equal "Kaia Updated", body["name"]
      assert_equal "kaia-new@mindyournow.com", body["email"]
    end
  end

  test "create_board_memberships adds kaia to all boards" do
    with_system_api_enabled do
      board = @account.boards.create!(name: "Test Board")
      post board_memberships_api_v1_system_user_path(@account.external_account_id)
      assert_response :created
      body = JSON.parse(response.body)
      assert_equal @account.boards.count, body["boards_total"]
      assert body["boards_added"] >= 1
    end
  end

  private

    def with_system_api_enabled
      original = ENV["ALLOW_SYSTEM_API"]
      ENV["ALLOW_SYSTEM_API"] = "true"
      yield
    ensure
      ENV["ALLOW_SYSTEM_API"] = original
    end
end
