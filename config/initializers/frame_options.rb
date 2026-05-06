# MIN-846: Remove X-Frame-Options so CSP frame-ancestors controls embedding.
# Rails defaults to SAMEORIGIN, which blocks cross-origin iframe usage even
# when CSP frame-ancestors explicitly allows it in some legacy browsers.
Rails.application.config.action_dispatch.default_headers.delete("X-Frame-Options")
