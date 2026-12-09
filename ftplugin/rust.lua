-- rustaceanvim owns test discovery and the cargo runner; there is no
-- separate test plugin. The mappings stay buffer-local to Rust files.
local map = vim.keymap.set

map("n", "<leader>Tt", "<cmd>RustLsp testables<CR>", { buffer = true, desc = "Rust: run test under cursor" })
map("n", "<leader>Tl", "<cmd>RustLsp! testables<CR>", { buffer = true, desc = "Rust: rerun last test" })
map("n", "<leader>Td", "<cmd>RustLsp debuggables<CR>", { buffer = true, desc = "Rust: debug target under cursor" })
map("n", "<leader>Tr", "<cmd>RustLsp runnables<CR>", { buffer = true, desc = "Rust: run target" })
