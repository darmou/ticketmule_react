# frozen_string_literal: true

# Pagy initializer file (43.x)
# See https://ddnexus.github.io/pagy/toolbox/configuration/initializer/

# Default items per page. The frontend always sends an explicit perPage,
# so this only applies to API clients that omit it.
Pagy::OPTIONS[:limit] = 10

# Allow the client to override the limit (capped at 100) via the `perPage`
# request param, e.g. /api/v1/tickets?page=2&perPage=30
Pagy::OPTIONS[:limit_key]    = 'perPage'
Pagy::OPTIONS[:client_limit] = 100

Pagy::OPTIONS.freeze
