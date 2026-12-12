defmodule DocShell.OpenApiFixtures.Resource do
  @moduledoc false
  use Ash.Resource, domain: DocShell.OpenApiFixtures.Domain

  attributes do
    uuid_primary_key(:id)
    attribute(:name, :string, public?: true)
  end

  actions do
    defaults([:read])
  end
end

defmodule DocShell.OpenApiFixtures.Domain do
  @moduledoc false
  use Ash.Domain, validate_config_inclusion?: false

  resources do
    resource(DocShell.OpenApiFixtures.Resource)
  end
end
