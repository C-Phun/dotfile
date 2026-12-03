local nesting_rules_ = {

  ['.git'] = {
    files = {
      '%.gitignore',
      '%.gitattributes',
      '%.gitmodules',
      '%.lfsconfig',
      '%.mailmap',
      '%.git-blame*',
      '%.pre-commit-config.yaml',
    },
    pattern = '%.git$',
  },
  ['.gitignore'] = {
    files = {
      '%.gitattributes',
      '%.gitmodules',
      '%.lfsconfig',
      '%.mailmap',
      '%.git-blame*',
      '%.pre-commit-config.yaml',
    },
    pattern = '%.gitignore$',
  },
  ['README.*'] = {
    files = {
      'AUTHORS',
      'BACKERS*',
      'CHANGELOG*',
      'CITATION*',
      'CODE_OF_CONDUCT*',
      'CODEOWNERS',
      'CONTRIBUTING*',
      'CONTRIBUTORS',
      'COPYING*',
      'CREDITS',
      'GOVERNANCE%.MD',
      'HISTORY%.MD',
      'LICENSE*',
      'MAINTAINERS',
      'README_*',
      'RELEASE_NOTES*',
      'ROADMAP%.MD',
      'SECURITY%.MD',
      'SPONSORS*',
      'README-*',
    },
    ignore_case = true,
    pattern = 'README%.(.*)$',
  },
  ------------------
  -- C/C++
  ------------------
  ['*.c'] = {
    files = { '%1%.h' },
    pattern = '(.*)%.c$',
  },
  ['*.cpp'] = {
    files = { '%1%.hpp', '%1%.h' },
    pattern = '(.*)%.cpp$',
  },
  ['*.cc'] = {
    files = { '%1%.hpp', '%1%.h' },
    pattern = '(.*)%.cc$',
  },
  ['.clangd'] = {
    files = { '.clang-format', '.clang-tidy', 'compile_commands.json' },
    pattern = '%.clangd$',
  },
  ['*.zig'] = {
    files = { '%1%.zig.zon' },
    pattern = '(.*)%.zig$',
  },
  ['CMake'] = {
    files = { 'CMakeSettings.json' },
    pattern = 'CMakeLists%.txt$',
  },
  ['SCons'] = {
    files = { '.sconsign.dblite' },
    pattern = 'SConstruct',
  },
  ['*.vcxproj'] = {
    files = { '%1%.vcxproj.filters', '%1%.vcxproj.user' },
    pattern = '(.*)%.vcxproj$',
  },
  ------------------
  -- C#
  ------------------
  ['*.sln'] = {
    files = {
      '%1%.sln.DotSettings.user',
      '*%.vcxproj',
      '*%.csproj',
      '.filenestings.json',
      'packages.lock.json',
    },
    pattern = '(.*)%.sln$',
  },
  ['*.csproj'] = {
    files = { 'packages.lock.json' },
    pattern = '(.*)%.csproj$',
  },
  ------------------
  ['docker'] = {
    files = { '.dockerignore' },
    pattern = 'dockerfile$',
    ignore_case = true,
  },
  ['flake.nix'] = {
    files = { 'flake.lock', 'default.nix', 'shell.nix' },
    pattern = 'flake%.nix$',
  },
  ['meta'] = {
    files = { '%1%.meta', '%1%.uid', '%1%.import', '%1%.bak' },
    pattern = '^(.*)$',
  },
}

return {
  'nvim-neo-tree/neo-tree.nvim',
  branch = 'v3.x',
  lazy = false, -- neo-tree lazily loads itself
  dependencies = {
    'nvim-lua/plenary.nvim',
    'MunifTanjim/nui.nvim',
    'echasnovski/mini.nvim',
    'nvim-tree/nvim-web-devicons',
    'alessandropietrobelli/dotnet-tree.nvim',
  },
  config = function()
    local highlights = require 'neo-tree.ui.highlights'
    local events = require 'neo-tree.events'

    local function on_move(data)
      Snacks.rename.on_rename_file(data.source, data.destination)
    end

    -- Is the cwd a .NET solution?
    local cwd = vim.fn.getcwd()
    local has_sln = #vim.fn.globpath(cwd, '*.sln', false, true) > 0
      or #vim.fn.globpath(cwd, '*.slnx', false, true) > 0

    local setup_opts = {
      -- always registered, so :Neotree dotnet-tree never errors
      sources = { 'filesystem', 'buffers', 'git_status', 'dotnet-tree' },
      nesting_rules = nesting_rules_,
      filesystem = {
        filtered_items = {
          visible = true,
        },
        use_libuv_file_watcher = true,
        default_component_configs = {
          symlink_target = { enabled = true },
        },
        follow_current_file = {
          enabled = true,
          leave_dirs_open = false,
        },
        components = {
          icon = function(config, node, state)
            local icon = config.default or ' '
            local padding = config.padding or ' '
            local highlight = config.highlight or highlights.FILE_ICON

            if node.type == 'directory' then
              highlight = highlights.DIRECTORY_ICON
              if node:is_expanded() then
                if string.match(node.name, '^%.') then
                  icon = '󰷏'
                else
                  icon = config.folder_open
                end
              else
                local icon_m, hl, is_default = MiniIcons.get('directory', node.name)
                if icon_m ~= nil and is_default == false then
                  icon = icon_m
                elseif string.match(node.name, '^%.') then
                  icon = '󰉖'
                else
                  icon = config.folder_closed
                end
              end
            elseif node.type == 'file' then
              local success, web_devicons = pcall(require, 'nvim-web-devicons')
              if success then
                local devicon, hl = web_devicons.get_icon(node.name, node.ext)
                icon = devicon or icon
                highlight = hl or highlight
              end
            end
            return {
              text = icon .. padding,
              highlight = highlight,
            }
          end,
        },
      },
      event_handlers = {
        {
          event = 'file_open_requested',
          handler = function()
            require('neo-tree.command').execute { action = 'close' }
          end,
        },
        { event = events.FILE_MOVED, handler = on_move },
        { event = events.FILE_RENAMED, handler = on_move },
      },
    }

    -- Only make dotnet-tree the default view inside a .NET solution
    if has_sln then
      setup_opts.default_source = 'dotnet-tree'
      setup_opts.source_selector = {
        winbar = true,
        sources = {
          { source = 'dotnet-tree', display_name = ' 󰘐 .NET' },
          { source = 'filesystem', display_name = '  Files' },
        },
      }
    end

    require('neo-tree').setup(setup_opts)

    vim.keymap.set('n', '<leader>e', '<cmd>Neotree toggle<cr>')

    vim.keymap.set('n', '<leader>dt', '<cmd>Neotree dotnet-tree reveal<cr>', {
      desc = 'Dotnet solution explorer',
    })

    vim.keymap.set('n', '<leader>-', function()
      local reveal_file = vim.fn.expand '%:p'
      if reveal_file == '' then
        reveal_file = vim.fn.getcwd()
      else
        local f = io.open(reveal_file, 'r')
        if f then
          f.close(f)
        else
          reveal_file = vim.fn.getcwd()
        end
      end
      require('neo-tree.command').execute {
        action = 'focus',
        source = 'filesystem',
        position = 'left',
        reveal_file = reveal_file,
        reveal_force_cwd = true,
      }
    end, { desc = 'Open neo-tree at current file or working directory' })
  end,
}
