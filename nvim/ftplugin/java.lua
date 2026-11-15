-- jdtls is started here by nvim-jdtls, not by mason-lspconfig (excluded in plugins/lsp.lua)

local root_dir = vim.fs.root(0, { ".git", "mvnw", "gradlew", "pom.xml", "build.gradle" }) or vim.fn.getcwd()

-- One workspace (index) per project root, independent of where nvim was started.
-- The hash keeps two projects with the same folder name apart.
local workspace_dir = vim.fn.stdpath("cache")
	.. "/jdtls/workspace/"
	.. vim.fn.fnamemodify(root_dir, ":t")
	.. "-"
	.. vim.fn.sha256(root_dir):sub(1, 8)

local config = {
	-- Mason's launcher picks the right config_linux/config_mac/... folder and sets the JVM flags
	cmd = {
		vim.fn.stdpath("data") .. "/mason/bin/jdtls",
		"--jvm-arg=-Xmx1g",
		"-data",
		workspace_dir,
	},
	root_dir = root_dir,
	-- nvim-jdtls doesn't read vim.lsp.config("*"), so pass cmp's capabilities (snippets) and ufo's folding here
	capabilities = vim.tbl_deep_extend("force", require("cmp_nvim_lsp").default_capabilities(), {
		textDocument = {
			foldingRange = { dynamicRegistration = false, lineFoldingOnly = true },
		},
	}),
}

require("jdtls").start_or_attach(config)
