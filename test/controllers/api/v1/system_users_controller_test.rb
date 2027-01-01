require "test_helper"

class Api::V1::SystemUsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @original_enabled = ENV["ALLOW_SYSTEM_API"]
    @original_token = ENV["PROVISIONING_TOKEN"]
    ENV["ALLOW_SYSTEM_API"] = "true"
    ENV["PROVISIONING_TOKEN"] = SecureRandom.hex(32)
    @headers = { "Authorization" => "Bearer #{ENV.fetch("PROVISIONING_TOKEN")}" }

    @account = accounts("37s")
    @kaia_identity = Identity.create!(email_address: "kaia+#{@account.external_account_id}@mindyournow.com")
    @kaia_user = @account.users.create!(identity: @kaia_identity, name: "Kaia", role: :member)
  end

  teardown do
    ENV["ALLOW_SYSTEM_API"] = @original_enabled
    ENV["PROVISIONING_TOKEN"] = @original_token
  end

  test "disabled service stays unavailable with valid credentials" do
    ENV["ALLOW_SYSTEM_API"] = nil
    get identity_api_v1_system_user_path(@account.external_account_id), headers: @headers
    assert_response :not_found
  end

  test "all actions require service authorization before account lookup" do
    original_email = @kaia_identity.email_address
    original_name = @kaia_user.name
    @account.boards.create!(name: "Private board", all_access: false, creator: users(:jason))
    original_access = @kaia_user.boards.pluck(:id).sort

    get identity_api_v1_system_user_path(@account.external_account_id)
    assert_response :unauthorized
    get identity_api_v1_system_user_path(0)
    assert_response :unauthorized
    patch identity_api_v1_system_user_path(@account.external_account_id),
      params: { name: "Updated", email: "updated@example.invalid" }, headers: { "Authorization" => "Bearer incorrect" }
    assert_response :unauthorized
    post board_memberships_api_v1_system_user_path(@account.external_account_id)
    assert_response :unauthorized

    assert_equal original_email, @kaia_identity.reload.email_address
    assert_equal original_name, @kaia_user.reload.name
    assert_equal original_access, @kaia_user.boards.pluck(:id).sort
  end

  test "missing configuration or a malformed credential denies access" do
    token = ENV.fetch("PROVISIONING_TOKEN")
    [ token, "Basic #{token}", "Bearer ", "Bearer #{token} extra" ].each do |value|
      get identity_api_v1_system_user_path(@account.external_account_id), headers: { "Authorization" => value }
      assert_response :unauthorized
    end

    [ nil, "", " " ].each do |value|
      ENV["PROVISIONING_TOKEN"] = value
      get identity_api_v1_system_user_path(@account.external_account_id), headers: @headers
      assert_response :unauthorized
    end
  end

  test "show_identity returns kaia user when enabled" do
    get identity_api_v1_system_user_path(@account.external_account_id), headers: @headers
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal @kaia_user.id, body["id"]
    assert_equal "Kaia", body["name"]
  end

  test "update_identity updates name and email" do
    patch identity_api_v1_system_user_path(@account.external_account_id), headers: @headers, params: {
      name: "Kaia Updated",
      email: "kaia-new@mindyournow.com"
    }
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal "Kaia Updated", body["name"]
    assert_equal "kaia-new@mindyournow.com", body["email"]
  end

  test "create_board_memberships adds kaia to all boards" do
    @account.boards.create!(name: "Test Board", all_access: false, creator: users(:jason))
    post board_memberships_api_v1_system_user_path(@account.external_account_id), headers: @headers
    assert_response :created
    body = JSON.parse(response.body)
    assert_equal @account.boards.count, body["boards_total"]
    assert body["boards_added"] >= 1
  end
end
