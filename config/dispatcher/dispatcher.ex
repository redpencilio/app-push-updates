defmodule Dispatcher do
  use Matcher
  define_accept_types [
    html: [ "text/html", "application/xhtml+html" ],
    json: [ "application/json", "application/vnd.api+json" ]
  ]

  define_layers [ :static, :services, :fallback, :not_found ]

  @any %{}
  @json %{ accept: %{ json: true }, layer: :services }
  @html %{ accept: %{ html: true } }

  ###
  ## STATIC
  ##
  ## Normally static resources which we can only fetch through using the
  ## next path because they lack the right Accept Type

  match "/assets/*path", %{ layer: :static } do
    Proxy.forward conn, path, "http://frontend/assets/"
  end

  ###
  ## CONTENT-NEGOTIATED ROUTES
  ##
  ## Some routes can be accessed either from the frontend or from the
  ## API.  Content negotiation will yield the right routes.  Basically,
  ## we should prefer the HTML if HTML is accepted so humans can see the
  ## right content.  Otherwise we yield the JSON response with the
  ## logical content.
  ##
  ## We position these together with content-negotiated routes for which
  ## only a single response should be supplied.

  match "/polling/*path", @json do
    Proxy.forward conn, path, "http://polling-push-update/"
  end

  match "/messages/*path", @json do
    Proxy.forward conn, path, "http://cache/messages/"
  end

  match "/tasks/*path", @json do
    Proxy.forward conn, path, "http://cache/tasks/"
  end

  match "/cache-monitor/*path", @json do
    Proxy.forward conn, path, "http://push-update-cache-monitor/"
  end

  match "/resource-monitor/*path", @json do
    Proxy.forward conn, path, "http://push-update-resource-monitor/"
  end

  ###
  ## 404 and fallback

  match "/*path", %{ accept: %{ html: true }, layer: :fallback } do
    Proxy.forward conn, [], "http://frontend/index.html"
  end

  match "/*_", %{ layer: :not_found } do
    send_resp( conn, 404, "Route not found.  See config/dispatcher.ex" )
  end
end
