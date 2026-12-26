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

# Changing this forces the base image apt layer to rebuild (set by the scheduled CI
# rebuild); toolchain images rebuild automatically because they build on base.
variable "CACHE_BUST" {
  default = ""
}

# Keep in sync with the FROM line in images/base/Dockerfile (used for tags only).
variable "UBUNTU_VERSION" {
  default = "24.04"
}

variable "ZEPHYR_VERSION" {
  default = "4.5.1"
}

variable "ZEPHYR_SDK_VERSION" {
  default = "1.0.1"
}

variable "ARM_GNU_VERSION" {
  default = "15.2.rel1"
}

variable "ESP_IDF_VERSION" {
  default = "v6.1.1"
}

group "default" {
  targets = ["base", "zephyr", "arm-gnu", "esp-idf"]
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
  args       = { CACHE_BUST = CACHE_BUST }
  labels     = { "org.opencontainers.image.description" = "Ubuntu ${UBUNTU_VERSION} with common embedded build tools and cppcheck (MISRA C:2012 addon)" }
  tags       = tags("base", "ubuntu-${UBUNTU_VERSION}")
  cache-from = GHA_CACHE != "" ? ["type=gha,scope=base"] : []
  cache-to   = GHA_CACHE != "" ? ["type=gha,scope=base,mode=max"] : []
}

target "zephyr" {
  inherits   = ["_common"]
  context    = "images/zephyr"
  contexts   = { base = "target:base" }
  args       = { ZEPHYR_VERSION = ZEPHYR_VERSION, ZEPHYR_SDK_VERSION = ZEPHYR_SDK_VERSION }
  labels     = { "org.opencontainers.image.description" = "Zephyr ${ZEPHYR_VERSION} development: west, Zephyr SDK ${ZEPHYR_SDK_VERSION} (ARM, ESP32)" }
  tags       = tags("zephyr", "${ZEPHYR_VERSION}-sdk${ZEPHYR_SDK_VERSION}")
  cache-from = GHA_CACHE != "" ? ["type=gha,scope=zephyr"] : []
  cache-to   = GHA_CACHE != "" ? ["type=gha,scope=zephyr,mode=max"] : []
}

target "arm-gnu" {
  inherits   = ["_common"]
  context    = "images/arm-gnu"
  contexts   = { base = "target:base" }
  args       = { ARM_GNU_VERSION = ARM_GNU_VERSION }
  labels     = { "org.opencontainers.image.description" = "Arm GNU Toolchain ${ARM_GNU_VERSION} (arm-none-eabi), OpenOCD and stlink tools for bare-metal Cortex-M" }
  tags       = tags("arm-gnu", ARM_GNU_VERSION)
  cache-from = GHA_CACHE != "" ? ["type=gha,scope=arm-gnu"] : []
  cache-to   = GHA_CACHE != "" ? ["type=gha,scope=arm-gnu,mode=max"] : []
}

target "esp-idf" {
  inherits   = ["_common"]
  context    = "images/esp-idf"
  contexts   = { base = "target:base" }
  args       = { ESP_IDF_VERSION = ESP_IDF_VERSION }
  labels     = { "org.opencontainers.image.description" = "ESP-IDF ${ESP_IDF_VERSION} development: idf.py and toolchains for ESP32" }
  tags       = tags("esp-idf", ESP_IDF_VERSION)
  cache-from = GHA_CACHE != "" ? ["type=gha,scope=esp-idf"] : []
  cache-to   = GHA_CACHE != "" ? ["type=gha,scope=esp-idf,mode=max"] : []
}
