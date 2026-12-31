vim.pack.add {
  { src = 'https://github.com/stevearc/oil.nvim', version = vim.version.range '*' },
  -- 'https://github.com/nvim-mini/mini.icons', -- optional dependency for icons
  'https://github.com/nvim-tree/nvim-web-devicons', -- use if prefer nvim-web-devicons
}

local get_hl_group_from_porcelain = function(status)
  local first_char = status:sub(1, 1)
  local second_char = status:sub(2, 2)
  local deciding_char
  if status == '??' then
    return "DiffChange"
  elseif first_char == ' ' then
    deciding_char = second_char
  elseif second_char == ' ' then
    deciding_char = first_char
  else
    deciding_char = first_char
  end

  if deciding_char == 'M' then
    return "GitSignsChange"
  elseif deciding_char == 'A' then
    return "GitSignsAdd"
  elseif deciding_char == 'D' then
    return "GitSignsDelete"
  elseif deciding_char == 'R' then
    return "GitSignsChange"
  elseif deciding_char == 'C' then
    return "GitSignsAdd"
  elseif deciding_char == 'U' then
    return "WarningMsg"
  end
  return "NonText"
end

require('oil.columns').register('git-status', {
  render = function(entry, conf)
    local name = entry[2]
    local type = entry[3]
    if type == 'directory' then
      local dir = require('oil').get_current_dir()
      if dir == nil then return { 'N/A', 'Error' } end
      local dir_no_prefix = dir:gsub('^oil://', '')
      local result = vim.system({ 'git', 'status', '--porcelain', '--', name }, { cwd = dir_no_prefix }):wait()
      if result.code ~= 0 then return { 'N/A', 'Error' } end
      local row_count = 0
      for _ in result.stdout:gmatch '\n' do
        row_count = row_count + 1
      end

      if row_count == 0 then
        return { '..', 'NonText' }
      elseif row_count == 1 then
        local row = result.stdout:gsub('\n', '')
        if row == '' then return { '..', 'NonText' } end
        if row:match '^(%W?%S+)' then
          local status = row:match '^(%W?%S+)'
          return { status, get_hl_group_from_porcelain(status) }
        end
      elseif row_count > 1 then
          local status = '??'
          return { status, get_hl_group_from_porcelain(status) }
      end

    end

    if type == 'file' then
      local dir = require('oil').get_current_dir()
      if dir == nil then return { 'N/A', 'Error' } end
      local dir_no_prefix = dir:gsub('^oil://', '')
      local result = vim.system({ 'git', 'status', '--porcelain', '--', name }, { cwd = dir_no_prefix }):wait()
      if result.code ~= 0 then return { 'N/A', 'Error' } end
      local row = result.stdout:gsub('\n', '')
      if row == '' then return { '..', 'NonText' } end
      -- take first word of row after space and return it
      if row:match '^(%W?%S+)' then
        local status = row:match '^(%W?%S+)'
        return { status, get_hl_group_from_porcelain(status) }
      end
      return { '..', 'NonText' }
    end
    return { '..', 'NonText' }
  end,

  parse = function(line, conf) return line:match '^(%S+)%s+(.*)$' end,
})

require('oil.columns').register('git-commit-author', {
  render = function(entry, conf)
    local name = entry[2]
    local type = entry[3]
    if type == 'directory' or type == 'file' then
      local dir = require('oil').get_current_dir()
      if dir == nil then return { 'N/A', 'Error' } end
      local dir_no_prefix = dir:gsub('^oil://', '')
      local result = vim.system({ 'git', 'log', '-1', '--pretty=%an', '--', name }, { cwd = dir_no_prefix }):wait()
      if result.code ~= 0 then return { 'N/A', 'Error' } end
      local row = result.stdout:gsub('\n', '')
      if row == '' then return { '' } end
      local author = row:match '^(%S+.*)$'
      -- if author has two words, take the initials of the first word and the second word
      if author and author:match '^(%S+)%s+(%S+)$' then
        local first_word, second_word = author:match '^(%S+)%s+(%S+)$'
        if first_word and second_word then author = first_word:sub(1, 1) .. second_word:sub(1, 1) end
      end
      return { author , 'NonText' }
    end
    return { '', 'NonText' }
  end,

  parse = function(line, conf) return line:match '^(%S+)%s+(.*)$' end,
})

require('oil.columns').register('git-commit-date', {
  render = function(entry, conf)
    local name = entry[2]
    local type = entry[3]
    if type == 'directory' or type == 'file' then
      local dir = require('oil').get_current_dir()
      if dir == nil then return { 'N/A', 'Error' } end
      local dir_no_prefix = dir:gsub('^oil://', '')
      local result = vim.system({ 'git', 'log', '-1', '--pretty=%cs', '--', name }, { cwd = dir_no_prefix }):wait()
      if result.code ~= 0 then return { 'N/A', 'Error' } end
      local row = result.stdout:gsub('\n', '')
      if row == '' then return { '' } end
      local date = row:match '^(%S+)$'
      return { date , 'NonText' }
    end
    return { '', 'NonText' }
  end,

  parse = function(line, conf) return line:match '^(%S+)%s+(.*)$' end,
})

require('oil').setup {
  keymaps = {
    ['\\'] = {
      function()
        local dir = vim.fn.getcwd()
        if dir == nil then
          print 'Could not determine current directory'
          return
        end
        local cmd_template = 'Neotree dir={dir}'
        local cmd = cmd_template:gsub('{dir}', dir)
        vim.cmd(cmd)
      end,
      mode = 'n',
      desc = 'Neotree in current dir',
    },
    ['<leader>`'] = {
      function()
        local oil = require 'oil'
        local dir = oil.get_current_dir()
        if dir == nil then
          print 'Could not determine current directory'
          return
        end
        local cmd_template = 'nvim -c "cd {dir}" -c ":e ."'
        local cmd = cmd_template:gsub('{dir}', dir)
        os.execute("tmux split-window -h '" .. cmd .. "'")
      end,
      mode = 'n',
      desc = 'Open dir in tmux split',
    },
    ['<leader>z'] = {
      function()
        local oil = require 'oil'
        local actions = require 'oil.actions'
        local entry = oil.get_cursor_entry()
        if entry == nil then
          print 'No file under cursor'
          return
        end
        if entry.type ~= 'file' then
          print 'Selected entry is not a file'
          return
        end
        if entry.name:sub(-4) ~= '.zip' then
          print 'Selected file is not a zip file'
          return
        end
        local dir = oil.get_current_dir()
        if dir == nil then
          print 'Could not determine current directory'
          return
        end
        local dir_without_oil_prefix = dir:gsub('^oil://', '')
        local file_path = dir_without_oil_prefix .. '/' .. entry.name
        local extract_dir = dir_without_oil_prefix .. '/' .. entry.name:gsub('%.zip$', '')
        local cmd_template = 'unzip "{file}" -d "{dir}"'
        local cmd = cmd_template:gsub('{file}', file_path):gsub('{dir}', extract_dir)
        os.execute(cmd)
        print('Extracted ' .. entry.name .. ' to ' .. extract_dir)
      end,
      mode = 'n',
      desc = 'Unzip zip file here',
    },
  },
}
vim.keymap.set('n', '-', '<cmd>Oil<cr>', { desc = 'Oil' })

local oil_extensions = {}
local oil_list_toggle = false
local oil_git_toggle = false
vim.keymap.set('n', '<leader>ol', function()
  oil_list_toggle = not oil_list_toggle
  oil_extensions.set_columns()
end, { desc = 'Toggle file details' })

oil_extensions.set_columns = function()
  if oil_list_toggle then
    if oil_git_toggle then
      require('oil').set_columns { 'icon', 'permissions', 'size', 'mtime', 'git-status', 'git-commit-date', 'git-commit-author' }
    else
      require('oil').set_columns { 'icon', 'permissions', 'size', 'mtime' }
    end
  else
    if oil_git_toggle then
      require('oil').set_columns { 'icon', 'git-status', 'git-commit-date', 'git-commit-author' }
    else
      require('oil').set_columns { 'icon' }
    end
  end
end

vim.keymap.set('n', '<leader>og', function()
  oil_git_toggle = not oil_git_toggle
  oil_extensions.set_columns()
end, { desc = 'Toggle git details' })

vim.keymap.set('n', '<leader>yrp', function()
  local oil = require 'oil'
  local file_path = oil.get_current_dir()
  if file_path == nil then
    file_path = vim.fn.expand '%:p'
    if file_path == '' then
      print 'No file path to copy'
      return
    end
  end
  local relative_path = vim.fn.fnamemodify(file_path, ':~:.')
  vim.fn.setreg('+', relative_path)
  print('Copied relative file path to clipboard: ' .. relative_path)
end, { desc = '[Y]ank [R]elative file [P]ath to clipboard' })

vim.keymap.set('n', '<leader>yap', function()
  local oil = require 'oil'
  local file_path = oil.get_current_dir()
  if file_path == nil then
    file_path = vim.fn.expand '%:p'
    if file_path == '' then
      print 'No file path to copy'
      return
    end
  end
  vim.fn.setreg('+', file_path)
  print('Copied file path to clipboard: ' .. file_path)
end, { desc = '[Y]ank [A]bsolute file [P]ath to clipboard' })

vim.keymap.set('n', '<leader>yp', function()
  local file_name = vim.fn.expand '%:t'
  vim.fn.setreg('+', file_name)
  print('Copied file name to clipboard: ' .. file_name)
end, { desc = '[Y]ank buffer name ([P]ath) to clipboard' })
