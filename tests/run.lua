local script = (arg and arg[0] or "tests/run.lua"):gsub("\\", "/")
local root = script:match("^(.*)/tests/[^/]+$") or "."

package.path = root .. "/tests/?.lua;" .. package.path

local harness = require("harness")
harness.setRoot(root)

harness.testFiles = {
	"tests/formula_test.lua",
	"tests/definition_test.lua",
	"tests/color_text_test.lua",
	"tests/api_test.lua",
	"tests/links_test.lua",
	"tests/saved_data_test.lua",
	"tests/json_test.lua",
	"tests/base64_test.lua",
	"tests/transfer_test.lua",
	"tests/transfer_options_test.lua",
	"tests/movers_test.lua",
	"tests/library_options_test.lua",
	"tests/log_test.lua",
	"tests/minimap_button_test.lua",
	"tests/about_options_test.lua",
	"tests/repo_test.lua",
}

for _, file in ipairs(harness.testFiles) do
	assert(loadfile(harness.path(file)))()
end

os.exit(harness.run() == 0 and 0 or 1)
