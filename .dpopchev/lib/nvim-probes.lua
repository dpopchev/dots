-- Probes of the nvim configuration, run by bin/nvim-check inside one headless nvim.
-- A probe is a function returning the list of its failed sub-check names; a stub prints a [WARN] line.
local M = {}

local registry = {}

local function probe(name, fn)
  registry[name] = fn
end

local function stub(name)
  registry[name] = false
end

-- Planned probes, in the default run order; each turns into a probe() in its own work item.
-- (none left: every planned probe is registered below)
local _ = stub

-- Print one line per probe on stdout: PASS, FAIL with the failed names, or the stub warning.
-- Lines go to the file named by NVIM_CHECK_OUT when set (plugin messages share stdout), else to stdout.
function M.run(names)
  local path = os.getenv("NVIM_CHECK_OUT")
  local out = io.stdout
  if path and path ~= "" then
    out = assert(io.open(path, "a"))
  end
  for _, name in ipairs(names) do
    local fn = registry[name]
    if fn == false then
      out:write("[WARN] not implemented yet: " .. name .. "\n")
    elseif fn == nil then
      out:write("FAIL " .. name .. ": unknown probe\n")
    else
      local ok, failed = pcall(fn)
      if not ok then
        out:write("FAIL " .. name .. ": error " .. (tostring(failed):gsub("%s+", " ")) .. "\n")
      elseif #failed == 0 then
        out:write("PASS " .. name .. "\n")
      else
        out:write("FAIL " .. name .. ": " .. table.concat(failed, " ") .. "\n")
      end
    end
    out:flush()
  end
  if out ~= io.stdout then
    out:close()
  end
end

-- keymaps: Select mode holds only nvim's own maps, a paste over a selection ending its line is not a column early,
-- and g/ opens a bare substitute where no word is under the cursor.
probe("keymaps", function()
  local failed = {}

  vim.api.nvim_exec_autocmds("User", { pattern = "VeryLazy" })
  require("lazy").load({ plugins = { "conform.nvim" } })
  local allowed = { ["<Tab>"] = true, ["<S-Tab>"] = true, ["<C-S>"] = true }
  for _, map in ipairs(vim.api.nvim_get_keymap("s")) do
    if not allowed[map.lhs] then
      table.insert(failed, "select-maps")
      break
    end
  end

  local saved_clipboard = vim.o.clipboard
  local saved_reg = vim.fn.getreginfo('"')
  vim.o.clipboard = ""
  vim.fn.setreg('"', "X")
  vim.cmd("enew")
  local buf = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "foo bar" })
  vim.cmd("normal 0wvep")
  local line = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1]
  vim.cmd("bwipeout! " .. buf)
  vim.fn.setreg('"', saved_reg)
  vim.o.clipboard = saved_clipboard
  if line ~= "foo X" then
    table.insert(failed, "visual-paste")
  end

  -- subst: normal-mode g/ leaves :%s/ with no error on an empty line, and :%s/<word>//c on a word.
  local function cmdline_after_gslash(lines, cursor)
    local scratch = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(scratch)
    vim.api.nvim_buf_set_lines(scratch, 0, -1, false, lines)
    vim.api.nvim_win_set_cursor(0, cursor)
    local seen = nil
    local id = vim.api.nvim_create_autocmd("CmdlineChanged", {
      callback = function()
        seen = vim.fn.getcmdline()
      end,
    })
    vim.v.errmsg = ""
    -- <C-c> leaves the command line unrun; <Esc> fed this way would run the substitute.
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("g/<C-c>", true, false, true), "mx", false)
    vim.api.nvim_del_autocmd(id)
    vim.api.nvim_buf_delete(scratch, { force = true })
    return seen, vim.v.errmsg
  end
  local empty_cmd, empty_err = cmdline_after_gslash({ "", "foo" }, { 1, 0 })
  local word_cmd = cmdline_after_gslash({ "foo foo" }, { 1, 0 })
  if not (empty_cmd == "%s/" and empty_err == "" and word_cmd == "%s/foo//c") then
    table.insert(failed, "subst")
  end

  return failed
end)

-- review: :ReviewChanges lists every changed file with a real path from a subdirectory, and below the home directory.
probe("review", function()
  local failed = {}
  local review = require("config.review")

  -- A caller (board close) may export GIT_DIR / GIT_WORK_TREE; the scratch repository must not see them.
  local saved_env = {}
  for _, key in ipairs({ "GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE" }) do
    saved_env[key] = vim.env[key]
    vim.env[key] = nil
  end

  -- subdir: a scratch repository, started from its sub/ folder.
  local dir = vim.fn.tempname()
  local old_cwd = vim.fn.getcwd()
  local function git(...)
    vim.fn.system({ "git", "-C", dir, "-c", "user.name=probe", "-c", "user.email=probe@example.invalid", ... })
  end
  vim.fn.mkdir(dir .. "/sub", "p")
  git("init", "-q")
  vim.fn.writefile({ "one" }, dir .. "/sub/t.txt")
  git("add", "sub/t.txt")
  git("commit", "-q", "-m", "init")
  vim.fn.writefile({ "one", "two" }, dir .. "/sub/t.txt")
  vim.fn.writefile({ "new" }, dir .. "/new_root.txt")
  vim.fn.writefile({ "new" }, dir .. "/sub/new_sub.txt")

  vim.cmd("cd " .. vim.fn.fnameescape(dir .. "/sub"))
  local ok = pcall(review.review_changes)
  local qf = ok and vim.fn.getqflist() or {}
  vim.cmd("silent! cclose")
  vim.cmd("cd " .. vim.fn.fnameescape(old_cwd))

  local good = #qf == 3
  for _, item in ipairs(qf) do
    local name = vim.api.nvim_buf_get_name(item.bufnr)
    if vim.fn.filereadable(name) ~= 1 then
      good = false
    end
    if name:sub(-9) == "sub/t.txt" and item.lnum ~= 2 then
      good = false
    end
  end
  if not good then
    table.insert(failed, "subdir")
  end
  vim.fn.setqflist({}, "r")
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_get_name(buf):find(dir, 1, true) then
      pcall(vim.api.nvim_buf_delete, buf, { force = true })
    end
  end
  vim.fn.delete(dir, "rf")
  for key, value in pairs(saved_env) do
    vim.env[key] = value
  end

  -- dot: the bare dot repository answers below the home directory.
  local home = vim.env.HOME
  local repo = type(review.repo) == "function" and review.repo(home .. "/.config/nvim") or nil
  if type(repo) ~= "table" or repo.root ~= home then
    table.insert(failed, "dot")
  end

  return failed
end)

-- open: the parsers of this repository's filetypes exist, a tmux file opens quietly, and a directory opens in nvim-tree.
probe("open", function()
  local failed = {}

  -- parsers: fish, gitcommit and git_rebase load without error.
  for _, lang in ipairs({ "fish", "gitcommit", "git_rebase" }) do
    local ok, loaded = pcall(vim.treesitter.language.add, lang)
    if not (ok and loaded == true) then
      table.insert(failed, "parsers")
      break
    end
  end

  -- quiet: a tmux.conf (filetype tmux, no parser exists) opens without a "no working parser" message.
  local messages = {}
  local saved_notify = vim.notify
  vim.notify = function(msg, ...)
    table.insert(messages, tostring(msg))
  end
  local qdir = vim.fn.tempname()
  vim.fn.mkdir(qdir, "p")
  local qfile = qdir .. "/tmux.conf"
  vim.fn.writefile({ "set -g mouse on" }, qfile)
  pcall(vim.cmd, "edit " .. vim.fn.fnameescape(qfile))
  local qbuf = vim.api.nvim_get_current_buf()
  vim.wait(200)
  vim.notify = saved_notify
  for _, msg in ipairs(messages) do
    if msg:find("no working parser", 1, true) then
      table.insert(failed, "quiet")
      break
    end
  end
  pcall(vim.api.nvim_buf_delete, qbuf, { force = true })
  vim.fn.delete(qdir, "rf")

  -- directory: :edit a scratch directory and give it up to 1000 ms to show an NvimTree window.
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, "p")
  local function tree_shown()
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "NvimTree" then
        return true
      end
    end
    return false
  end
  local before = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    before[buf] = true
  end
  pcall(vim.cmd, "edit " .. vim.fn.fnameescape(dir))
  vim.wait(1000, tree_shown, 20)
  if not tree_shown() then
    table.insert(failed, "directory")
  end
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_is_valid(win) and vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "NvimTree" then
      pcall(vim.api.nvim_win_close, win, true)
    end
  end
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if not before[buf] then
      pcall(vim.api.nvim_buf_delete, buf, { force = true })
    end
  end
  vim.fn.delete(dir, "rf")

  return failed
end)

-- diff: diff mode does not ignore whitespace, and <leader>gD diffs against the last commit.
probe("diff", function()
  local failed = {}

  -- whitespace: two scratch buffers in two windows under :diffthis.
  -- OptionSet does not fire while nvim is still starting (this probe runs from -c), so it is fired by hand
  -- once a window is in diff mode, as a running session would have it.
  local saved_diffopt = vim.o.diffopt
  vim.cmd("enew")
  local buf1 = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_set_lines(buf1, 0, -1, false, { "a b" })
  vim.cmd("diffthis")
  vim.api.nvim_exec_autocmds("OptionSet", { pattern = "diff" })
  vim.cmd("vnew")
  local buf2 = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_set_lines(buf2, 0, -1, false, { "ab" })
  vim.cmd("diffthis")
  vim.api.nvim_exec_autocmds("OptionSet", { pattern = "diff" })
  if vim.o.diffopt:find("iwhiteall", 1, true) then
    table.insert(failed, "whitespace")
  end
  vim.cmd("diffoff!")
  vim.cmd("silent! only")
  for _, buf in ipairs({ buf2, buf1 }) do
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
  end
  vim.o.diffopt = saved_diffopt

  -- last-commit: a scratch repository, f.txt committed v1 then v2, v3 in the working tree.
  local saved_env = {}
  for _, key in ipairs({ "GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE" }) do
    saved_env[key] = vim.env[key]
    vim.env[key] = nil
  end
  local dir = vim.fn.tempname()
  local old_cwd = vim.fn.getcwd()
  local before = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    before[buf] = true
  end
  local function git(...)
    vim.fn.system({ "git", "-C", dir, "-c", "user.name=probe", "-c", "user.email=probe@example.invalid", ... })
  end
  vim.fn.mkdir(dir, "p")
  git("init", "-q")
  local file = dir .. "/f.txt"
  for _, v in ipairs({ "v1", "v2" }) do
    vim.fn.writefile({ v }, file)
    git("add", "f.txt")
    git("commit", "-q", "-m", v)
  end
  vim.fn.writefile({ "v3" }, file)

  local function diff_wins()
    local wins = {}
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.wo[win].diff then
        table.insert(wins, win)
      end
    end
    return wins
  end

  local good = false
  local ok = pcall(function()
    vim.cmd("cd " .. vim.fn.fnameescape(dir))
    vim.cmd("edit " .. vim.fn.fnameescape(file))
    local main = vim.api.nvim_get_current_win()
    vim.wait(3000, function()
      return require("gitsigns.cache").cache[vim.api.nvim_get_current_buf()] ~= nil
    end, 20)
    local keys = vim.api.nvim_replace_termcodes("<leader>gD", true, false, true)
    vim.api.nvim_feedkeys(keys, "mx", false)
    vim.wait(3000, function()
      return #diff_wins() >= 2
    end, 20)
    for _, win in ipairs(diff_wins()) do
      if win ~= main then
        local lines = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
        good = lines[1] == "v2"
      end
    end
  end)
  if not (ok and good) then
    table.insert(failed, "last-commit")
  end

  pcall(vim.cmd, "diffoff!")
  pcall(vim.cmd, "silent! only")
  pcall(vim.cmd, "cd " .. vim.fn.fnameescape(old_cwd))
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if not before[buf] then
      pcall(vim.api.nvim_buf_delete, buf, { force = true })
    end
  end
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_get_name(buf):find(dir, 1, true) then
      pcall(vim.api.nvim_buf_delete, buf, { force = true })
    end
  end
  -- A gitsigns attach scheduled for the scratch repository runs git there; let it finish before the directory goes.
  vim.wait(200)
  vim.fn.delete(dir, "rf")
  vim.o.diffopt = saved_diffopt
  for key, value in pairs(saved_env) do
    vim.env[key] = value
  end

  return failed
end)

-- no-dead-config: settings that read as if they act, and do: telescope undo layout, reference jumps in Python, window matches, dead lines.
probe("no-dead-config", function()
  local failed = {}
  local before = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    before[buf] = true
  end
  local win = vim.api.nvim_get_current_win()
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, "p")

  -- undo-layout: the undo extension config holds side_by_side once telescope is loaded.
  local loaded = pcall(function()
    require("lazy").load({ plugins = { "telescope.nvim" } })
  end)
  local ok_cfg, undo = pcall(function()
    return require("telescope._extensions")._config.undo
  end)
  if not (loaded and ok_cfg and type(undo) == "table" and undo.side_by_side == true) then
    table.insert(failed, "undo-layout")
  end

  -- reference-keys: both reference maps exist and the Python buffer does not shadow them.
  vim.fn.writefile({ "x = 1" }, dir .. "/a.py")
  pcall(vim.cmd, "edit " .. vim.fn.fnameescape(dir .. "/a.py"))
  vim.wait(200)
  local lhs = {}
  for _, map in ipairs(vim.api.nvim_get_keymap("n")) do
    if map.desc == "Next reference" or map.desc == "Prev reference" then
      lhs[map.desc] = map.lhs
    end
  end
  local keys_ok = lhs["Next reference"] ~= nil and lhs["Prev reference"] ~= nil
  if keys_ok then
    for _, key in pairs(lhs) do
      local info = vim.fn.maparg(key, "n", false, true)
      if type(info) ~= "table" or info.buffer ~= 0 then
        keys_ok = false
      end
    end
  end
  if not keys_ok then
    table.insert(failed, "reference-keys")
  end

  -- window-matches: opening more files in one window adds no matches.
  for _, name in ipairs({ "b.txt", "c.txt", "d.txt" }) do
    vim.fn.writefile({ "x" }, dir .. "/" .. name)
  end
  vim.cmd("edit " .. vim.fn.fnameescape(dir .. "/b.txt"))
  local count = #vim.fn.getmatches()
  vim.cmd("edit " .. vim.fn.fnameescape(dir .. "/c.txt"))
  vim.cmd("edit " .. vim.fn.fnameescape(dir .. "/d.txt"))
  if #vim.fn.getmatches() ~= count then
    table.insert(failed, "window-matches")
  end

  -- dead-lines: read the tracked files, never run them.
  local config = vim.fn.stdpath("config")
  local function holds(rel, needle)
    for _, line in ipairs(vim.fn.readfile(config .. "/" .. rel)) do
      if line:find(needle, 1, true) then
        return true
      end
    end
    return false
  end
  if holds("lua/plugins/snacks.lua", "_G.dd") or holds("lua/config/checkhealth.lua", "noice") then
    table.insert(failed, "dead-lines")
  end

  -- restore: the window shows its first buffer again, the scratch buffers are gone, the matches are cleared.
  -- (:edit reuses a lone empty buffer, so a buffer that existed before may now be a scratch file.)
  vim.api.nvim_set_current_win(win)
  vim.cmd("enew")
  pcall(vim.fn.clearmatches, win)
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if not before[buf] or vim.api.nvim_buf_get_name(buf):find(dir, 1, true) then
      pcall(vim.api.nvim_buf_delete, buf, { force = true })
    end
  end
  vim.fn.delete(dir, "rf")

  return failed
end)

-- dot-picker: config.dot lists the tracked dotfiles, and <leader>f. is mapped to the Dotfiles picker.
probe("dot-picker", function()
  local failed = {}

  -- files: config.dot.files() returns a list holding .vimrc and .config/nvim/init.lua.
  local ok, dot = pcall(require, "config.dot")
  local found = {}
  if ok and type(dot) == "table" and type(dot.files) == "function" then
    local ok_files, list = pcall(dot.files)
    if ok_files and type(list) == "table" then
      for _, path in ipairs(list) do
        found[path] = true
      end
    end
  end
  if not (found[".vimrc"] and found[".config/nvim/init.lua"]) then
    table.insert(failed, "files")
  end

  -- key: a normal-mode map <leader>f. whose desc holds Dotfiles (telescope loads lazily, so load it first).
  pcall(function()
    require("lazy").load({ plugins = { "telescope.nvim" } })
  end)
  local want = vim.api.nvim_replace_termcodes("<leader>f.", true, false, true)
  local key_ok = false
  for _, map in ipairs(vim.api.nvim_get_keymap("n")) do
    local lhs = vim.api.nvim_replace_termcodes(map.lhs, true, false, true)
    if lhs == want and type(map.desc) == "string" and map.desc:find("Dotfiles", 1, true) then
      key_ok = true
      break
    end
  end
  if not key_ok then
    table.insert(failed, "key")
  end

  return failed
end)

-- copilot-secrets: one rule names the secret files, and the copilot.lua spec asks it before Copilot attaches.
-- The spec is read through lazy.core, never loaded, so no Copilot server starts.
probe("copilot-secrets", function()
  local failed = {}

  -- rule: config.secrets.is_secret is true for env files, ssh files and keys, false for look-alikes.
  local ok, secrets = pcall(require, "config.secrets")
  local rule_ok = ok and type(secrets) == "table" and type(secrets.is_secret) == "function"
  if rule_ok then
    local cases = {
      ["/x/.env"] = true,
      ["/x/.env.local"] = true,
      ["/x/.ssh/config"] = true,
      ["/x/id_ed25519"] = true,
      ["/x/main.py"] = false,
      ["/x/environment.md"] = false,
    }
    for path, want in pairs(cases) do
      local called, got = pcall(secrets.is_secret, path)
      if not (called and got == want) then
        rule_ok = false
      end
    end
  end
  if not rule_ok then
    table.insert(failed, "rule")
  end

  -- wired: the merged opts of the copilot.lua spec hold a function should_attach.
  local wired = false
  pcall(function()
    local spec = require("lazy.core.config").plugins["copilot.lua"]
    local opts = require("lazy.core.plugin").values(spec, "opts", false)
    wired = type(opts) == "table" and type(opts.should_attach) == "function"
  end)
  if not wired then
    table.insert(failed, "wired")
  end

  return failed
end)

-- goal: ZG flattens a /goal that tmux pasted wrapped, with a ^M per row, into one line.
-- The probe never presses ZG, since it writes and quits.
probe("goal", function()
  local failed = {}

  -- flatten: the wrapped rows become one line from /goal; a buffer without /goal gives nil.
  local ok, goal = pcall(require, "config.goal")
  local flat_ok = ok and type(goal) == "table" and type(goal.flatten) == "function"
  if flat_ok then
    local called, got = pcall(goal.flatten, { "  paste: /goal a --depth\r", "    1 b\r" })
    local called_none, none = pcall(goal.flatten, { "hello" })
    flat_ok = called and got == "/goal a --depth 1 b" and called_none and none == nil
  end
  if not flat_ok then
    table.insert(failed, "flatten")
  end

  -- key: a normal-mode ZG whose desc names the goal.
  local map = vim.fn.maparg("ZG", "n", false, true)
  if not (type(map.desc) == "string" and map.desc:find("Goal", 1, true)) then
    table.insert(failed, "key")
  end

  -- unix: reformat leaves a buffer read with CRLF endings as one line in unix format, so :x writes no ^M.
  local unix_ok = ok and type(goal) == "table" and type(goal.reformat) == "function"
  if unix_ok then
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "  paste: /goal a --depth", "    1 b" })
    vim.bo[buf].fileformat = "dos"
    local called = pcall(goal.reformat, buf)
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    unix_ok = called
      and #lines == 1
      and lines[1] == "/goal a --depth 1 b"
      and vim.bo[buf].fileformat == "unix"
    vim.api.nvim_buf_delete(buf, { force = true })
  end
  if not unix_ok then
    table.insert(failed, "unix")
  end

  return failed
end)

-- csv-view: a CSV opens with the csvview table view attached and its columns in different highlight groups.
-- csvview renders from a decoration provider, so the colors sub-check redraws while it waits.
probe("csv-view", function()
  local failed = {}

  local path = vim.fn.tempname() .. ".csv"
  vim.fn.writefile({ "id,name,city", "1,ann,sofia", "22,bob,varna" }, path)
  vim.cmd.edit(vim.fn.fnameescape(path))
  local buf = vim.api.nvim_get_current_buf()

  -- view: csvview is attached to the buffer within 3000 ms.
  local ok, csvview = pcall(require, "csvview")
  local view_ok = ok and type(csvview) == "table" and type(csvview.is_enabled) == "function"
  if view_ok then
    view_ok = vim.wait(3000, function()
      local called, on = pcall(csvview.is_enabled, buf)
      return called and on == true
    end, 50)
  end
  if not view_ok then
    table.insert(failed, "view")
  end

  -- colors: the extmarks of the buffer, over every namespace, hold at least two different CsvViewCol groups.
  local function column_groups()
    local seen, count = {}, 0
    for _, ns in pairs(vim.api.nvim_get_namespaces()) do
      for _, mark in ipairs(vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, { details = true })) do
        local group = mark[4].hl_group
        if type(group) == "string" and group:match("^CsvViewCol%d$") and not seen[group] then
          seen[group] = true
          count = count + 1
        end
      end
    end
    return count
  end
  local colors_ok = view_ok
    and vim.wait(3000, function()
      vim.cmd("redraw")
      return column_groups() >= 2
    end, 50)
  if not colors_ok then
    table.insert(failed, "colors")
  end

  -- restore: later probes see no csv buffer and no temp file.
  vim.api.nvim_buf_delete(buf, { force = true })
  vim.fn.delete(path)

  return failed
end)

-- jsonls: the JSON language server is enabled and runs vscode-json-language-server.
probe("jsonls", function()
  local failed = {}
  if not vim.lsp.is_enabled("jsonls") then
    table.insert(failed, "enabled")
  end
  local cfg = vim.lsp.config["jsonls"]
  local cmd = cfg and type(cfg.cmd) == "table" and cfg.cmd[1]
  if cmd ~= "vscode-json-language-server" then
    table.insert(failed, "cmd")
  end
  return failed
end)

-- lock-path: lazy.nvim reads the lock of the named host (DOTS_HOST, else the first line of ~/.dpopchev/host).
probe("lock-path", function()
  local failed = {}
  local config = vim.fn.stdpath("config")
  local saved_host, saved_home = vim.env.DOTS_HOST, vim.env.HOME
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, "p")

  local ok, err = pcall(function()
    local host = require("config.host")

    -- wired: lazy.nvim runs with the lockfile the module names, as nvim started.
    if require("lazy.core.config").options.lockfile ~= host.lockfile() then
      table.insert(failed, "wired")
    end

    -- named: DOTS_HOST decides.
    vim.env.DOTS_HOST = "t490"
    if host.lockfile() ~= config .. "/hosts/t490/lazy-lock.json" then
      table.insert(failed, "named")
    end

    -- file: no DOTS_HOST, the first line of $HOME/.dpopchev/host decides.
    vim.env.DOTS_HOST = nil
    vim.env.HOME = dir
    vim.fn.mkdir(dir .. "/.dpopchev", "p")
    vim.fn.writefile({ "t490" }, dir .. "/.dpopchev/host")
    if host.lockfile() ~= config .. "/hosts/t490/lazy-lock.json" then
      table.insert(failed, "file")
    end

    -- none: neither names a host, the lazy.nvim default stays.
    vim.fn.delete(dir .. "/.dpopchev", "rf")
    if host.lockfile() ~= config .. "/lazy-lock.json" then
      table.insert(failed, "none")
    end
  end)

  vim.env.DOTS_HOST = saved_host
  vim.env.HOME = saved_home
  vim.fn.delete(dir, "rf")
  if not ok then
    error(err)
  end
  return failed
end)

-- lock: each host holds its lazy-lock.json, and the named host's lockfile is a readable one.
probe("lock", function()
  local failed = {}
  local config = vim.fn.stdpath("config")

  -- polystudio, t490: the lock reads, decodes and pins lazy.nvim.
  for _, host in ipairs({ "polystudio", "t490" }) do
    local path = config .. "/hosts/" .. host .. "/lazy-lock.json"
    local ok, lock = pcall(function()
      return vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
    end)
    if not ok or type(lock) ~= "table" or type(lock["lazy.nvim"]) ~= "table" or not lock["lazy.nvim"].commit then
      table.insert(failed, host)
    end
  end

  -- named: DOTS_HOST names a readable lockfile.
  local saved_host = vim.env.DOTS_HOST
  vim.env.DOTS_HOST = "polystudio"
  local ok, path = pcall(function()
    return require("config.host").lockfile()
  end)
  vim.env.DOTS_HOST = saved_host
  if not ok or vim.fn.filereadable(path) ~= 1 then
    table.insert(failed, "named")
  end
  return failed
end)

M.probe = probe

_G.NvimProbes = M
