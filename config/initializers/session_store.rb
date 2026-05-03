# MIN-846: Allow cross-origin embedding of Fizzy via SameSite=None cookies.
# This is required for the Mind Your Now /boards iframe integration.
Rails.application.config.session_store :cookie_store,
  key: "_fizzy_session",
  same_site: :none,
  secure: true
