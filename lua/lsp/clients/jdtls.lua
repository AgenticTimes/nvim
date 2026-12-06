-- LSP 客户端:jdtls(Java/Kotlin)
-- configuration.runtimes 的 JDK 路径从 SDKMAN 解析，可用 SDKMAN_CANDIDATES_DIR 覆盖。
local capabilities = require("lsp.utils").capabilities

-- 从 SDKMAN candidates 目录按版本前缀解析 JDK 根目录
local function sdkman_jdk(prefix)
  local base = (vim.env.SDKMAN_CANDIDATES_DIR or vim.fn.expand("~/.sdkman/candidates")) .. "/java"
  return vim.fn.glob(base .. "/" .. prefix .. "*", false, true)[1] or ""
end
local JDK17 = sdkman_jdk("17.")
local JDK21 = sdkman_jdk("21.")

-- 格式化样式文件(仓库内)
local eclipse_style_xml = vim.fn.expand("~/.config/nvim/lua/lsp/eclipse-java-google-style.xml")

return {
  name = "jdtls",
  config = {
    capabilities = capabilities,
    cmd = { "jdtls" },
    filetypes = { "java", "kotlin" },
    root_markers = {
      "pom.xml",
      "gradle.build",
      "gradle.build.kts",
      "build.gradle",
      "build.gradle.kts",
      ".git",
    },
    settings = {
      java = {
        signatureHelp = { enabled = true },
        contentProvider = { preferred = "fernflower" },
        completion = {
          favoriteStaticMembers = {
            "org.hamcrest.MatcherAssert.assertThat",
            "org.hamcrest.Matchers.*",
            "org.hamcrest.CoreMatchers.*",
            "org.junit.jupiter.api.Assertions.*",
            "java.util.Objects.requireNonNull",
            "java.util.Objects.requireNonNullElse",
            "org.junit.jupiter.api.Assertions.*",
          },
          filteredTypes = {
            "com.sun.*",
            "io.micrometer.shaded.*",
            "java.awt.*",
            "jdk.*",
            "sun.*",
          },
        },
        sources = {
          organizeImports = {
            starThreshold = 9999,
            staticStarThreshold = 9999,
          },
        },
        codeGeneration = {
          toString = {
            template = "${object.className}{${member.name()}=${member.value}, ${otherMembers}}",
          },
          useBlocks = true,
        },
        configuration = {
          runtimes = {
            {
              name = "JavaSE-17",
              path = JDK17,
              default = true,
            },
            {
              name = "JavaSE-21",
              path = JDK21,
              default = true,
            },
          },
        },
        format = {
          settings = {
            url = eclipse_style_xml,
            profile = "GoogleStyle",
          },
        },
      },
    },
    init_options = {
      trace = "off",
    },
  },
}
