# Build definition for all images. Toolchain images build on top of "base" through
# the "base" build context, so a pull request can build the whole chain without
# pushing anything.
#
#   docker buildx bake --load          # build everything locally
#   docker buildx bake --print         # show the resolved configuration

variable "REGISTRY" {
  default = "ghcr.io/hosamsultan/embedded-dev-images"
}

# Set to any value in CI to use the GitHub Actions layer cache.
variable "GHA_CACHE" {
  default = ""
}

# Commit SHA (set by CI) for immutable sha-<commit> tags.
variable "GIT_SHA" {
  default = ""
}

# Tags for an image: <version>, latest and, in CI, sha-<short commit>.
function "tags" {
  params = [image, version]
  result = concat(
    ["${REGISTRY}/${image}:${version}", "${REGISTRY}/${image}:latest"],
    GIT_SHA != "" ? ["${REGISTRY}/${image}:sha-${substr(GIT_SHA, 0, 7)}"] : []
  )
}

variable "UBUNTU_VERSION" {
  default = "24.04"
}

group "default" {
  targets = ["base"]
}

target "_common" {
  labels = {
    "org.opencontainers.image.source"   = "https://github.com/hosamsultan/embedded-dev-images"
    "org.opencontainers.image.licenses" = "Apache-2.0"
    "org.opencontainers.image.vendor"   = "Hossam Sultan"
  }
}

target "base" {
  inherits   = ["_common"]
  context    = "images/base"
  args       = { UBUNTU_VERSION = UBUNTU_VERSION }
  labels     = { "org.opencontainers.image.description" = "Ubuntu ${UBUNTU_VERSION} with common embedded build tools" }
  tags       = tags("base", "ubuntu-${UBUNTU_VERSION}")
  cache-from = GHA_CACHE != "" ? ["type=gha,scope=base"] : []
  cache-to   = GHA_CACHE != "" ? ["type=gha,scope=base,mode=max"] : []
}
