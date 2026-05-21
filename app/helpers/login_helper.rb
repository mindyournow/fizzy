module LoginHelper
  # MIN-846: when EXTERNAL_LOGIN_URL is set, unauthenticated visitors are sent
  # to an external identity provider (Mind Your Now) rather than Fizzy's own
  # login. The IdP authenticates the user, mints a Fizzy session transfer, and
  # returns them to the URL they originally requested (passed as return_to).
  def login_url
    if (external = ENV["EXTERNAL_LOGIN_URL"]).present?
      "#{external}?return_to=#{CGI.escape(request.original_url)}"
    else
      main_app.new_session_path(script_name: nil)
    end
  end

  def logout_url
    main_app.new_session_path
  end

  def redirect_to_login_url
    redirect_to login_url, allow_other_host: true
  end

  def redirect_to_logout_url
    redirect_to logout_url, allow_other_host: true
  end
end
