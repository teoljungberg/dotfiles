setglobal autoread
setglobal autowrite
setglobal backspace=indent,eol,start
setglobal backupskip=/tmp/*,/private/tmp/*
setglobal cmdheight=2
setglobal display=lastline
setglobal encoding=utf-8
setglobal guifont=JetBrains\ Mono\ NL:h15
setglobal history=200
setglobal incsearch
setglobal laststatus=2
setglobal listchars=tab:>\ ,trail:-,extends:>,precedes:<,nbsp:+
setglobal modelines=0
setglobal mouse=nvi
setglobal noequalalways
setglobal nojoinspaces
setglobal path=.,,
setglobal scrolloff=1
setglobal sessionoptions-=buffers,curdir sessionoptions+=sesdir,globals
setglobal shiftround
setglobal showcmd
setglobal sidescrolloff=5
setglobal smartcase
setglobal statusline=[%n]\ %<%f\ %h%m%r%w%=%-14.(%l,%c%V%)\ %P
setglobal tags-=./tags tags-=./tags; tags^=./tags;
setglobal title
setglobal ttimeout
setglobal ttimeoutlen=50
setglobal updatetime=100
setglobal viminfo=!,'20,<50,s10,h
setglobal wildmenu
setglobal wildmode=full

let s:user_and_hostname_if_ssh = !empty($SSH_CONNECTION . $SSH_TTY) ? $USER . '@' . hostname() . ':' : ''
let &g:titlestring = s:user_and_hostname_if_ssh . '%{v:progname} %{fnamemodify(getcwd(), ":~")}'

if has('gui_macvim')
  setglobal macmeta

  let macvim_skip_cmd_opt_movement = 1
  let macvim_skip_colorscheme = 1
endif

if exists('+linebreak')
  setglobal showbreak=\ +
endif

if $TERM =~# '^screen\|^tmux' && empty($SSH_TTY) && len($TMUX) && exists('+ttymouse')
  setglobal ttymouse=xterm2
endif

" Re-run terminal init to restore any mangled key sequences.
if !has('nvim') && !has('gui_running')
  let &term = &term
endif

if has('vim_starting')
  set commentstring=#\ %s
  set complete+=kspell
  set complete-=i
  set completefunc=syntaxcomplete#Complete
  set nofoldenable
  set nohidden
  set nowrap
  set numberwidth=5
  set omnifunc=syntaxcomplete#Complete
  set signcolumn=auto
  set spellfile=~/.vim/spell/en.utf-8.add
  set synmaxcol=500

  if exists('+breakindent')
    set breakindent
  endif

  if exists('+undofile')
    set undofile
  endif
endif

let &t_SI = "\e[6 q"
let &t_SR = "\e[4 q"
let &t_EI = "\e[2 q"

let g:is_posix = 1

if exists('+undodir') && !has('nvim')
  let s:data_home = expand('~/.cache/vim/')

  let &undodir = s:data_home . 'undo//'
  let &directory = s:data_home . 'swap//'
  let &backupdir = s:data_home . 'backup//'

  if !isdirectory(&undodir) | call mkdir(&undodir, 'p') | endif
  if !isdirectory(&directory) | call mkdir(&directory, 'p') | endif
  if !isdirectory(&backupdir) | call mkdir(&backupdir, 'p') | endif
endif

if has('nvim')
  setglobal runtimepath^=~/.vim/
  setglobal runtimepath+=~/.vim/after
elseif !has('packages')
  setglobal runtimepath^=~/.vim/pack/*/start/*
  setglobal runtimepath+=~/.vim/pack/*/start/*/after
endif

if has('packages')
  let &g:packpath = &runtimepath

  packadd! cfilter
  if !has('nvim')
    packadd! matchit
  endif
else
  runtime macros/matchit.vim
endif

if !has('nvim')
  silent! runtime ftplugin/man.vim
endif

" `syntax enable` must come after :filetype. When run first, it runs filetype
" detection while this file is still loading, and in Neovim the autocmds
" below then never run for the file passed on the command line.
filetype plugin indent on
syntax enable

setglobal grepformat=%f:%l:%c:%m,%f:%l:%m,%f:%l%m,%f\ \ %l%m
if executable('rg')
  setglobal grepprg=rg\ --hidden\ --vimgrep
else
  setglobal grepprg=grep\ -rnH\ --exclude-dir\ .git\ $*\ /dev/null
endif

function! s:file_with_lines(lines)
  return expand('%') . ':' . join(uniq(a:lines), '-')
endfunction

function! s:yank_file_path_with_line()
  let register = has('clipboard') ? '*' : '"'
  call setreg(register, s:file_with_lines([line('.')]))
endfunction

function! s:yank_file_path_with_range() range
  let register = has('clipboard') ? '*' : '"'
  call setreg(register, s:file_with_lines([a:firstline, a:lastline]))
endfunction

function! s:append_to_todo(path) abort
  if exists('*FugitiveWorkTree')
    let git_root = FugitiveWorkTree()
  else
    let command = printf(
          \ 'git -C %s rev-parse --show-toplevel',
          \  shellescape(expand('%:p:h'))
          \ )
    let git_root = system(command)
    if v:shell_error
      return
    endif
    let git_root = substitute(git_root, '\n*$', '', '')
  endif
  if empty(git_root)
    return
  endif
  let todo_path = fnamemodify(git_root . '/TODO.md', ':p')
  let todo_winnr = bufwinnr(bufnr(todo_path, 0))
  if todo_winnr > 0
    execute todo_winnr . 'wincmd w'
  else
    execute 'split ' . todo_path
  endif
  if line('$') == 1 && empty(getline(1))
    call setline(1, a:path . ' - ')
  else
    call append('$', a:path . ' - ')
  endif
  execute 'resize ' . max([line('$'), 10])
  normal! G
  startinsert!
endfunction

function! s:todo_with_line()
  call s:append_to_todo(s:file_with_lines([line('.')]))
endfunction

function! s:todo_with_range() range
  call s:append_to_todo(s:file_with_lines([a:firstline, a:lastline]))
endfunction

function! s:clear_multicursors()
  if exists('v:cascading')
    call nvim_buf_clear_namespace(0, nvim_create_namespace('nvim.multicursor'), 0, -1)
  endif
endfunction

cnoremap <C-N> <Down>
cnoremap <C-P> <Up>
cnoremap <C-R><C-L> <C-R>=substitute(getline('.'), '^\s*', '', '')<CR>
cnoremap <C-R>W <C-R><C-A>
nnoremap <silent> <Space> :<C-U>call getchar()<CR>
nnoremap <silent> <Space>y :<C-U>call <SID>yank_file_path_with_line()<CR>
vnoremap <silent> <Space>y :call <SID>yank_file_path_with_range()<CR>
nnoremap <silent> <Space>t :<C-U>call <SID>todo_with_line()<CR>
vnoremap <silent> <Space>t :call <SID>todo_with_range()<CR>
nnoremap <Leader>d :bdelete<CR>
nnoremap <C-J> <C-w>w
nnoremap <C-K> <C-w>W
nnoremap <silent> <C-L>
      \ :<C-U>call <SID>clear_multicursors()
      \ <Bar>nohlsearch <C-R>=has('diff') ? "\<Bar>diffupdate" : ''<CR><CR><C-L>
nnoremap <silent> <C-W>z
      \ :<C-U>wincmd z
      \ <Bar>cclose
      \ <Bar>lclose
      \ <Bar>pclose
      \ <Bar>helpclose
      \ <CR>
if len(maparg('Q', 'n')) == 0
  nnoremap Q @q
endif
nnoremap Y y$
nnoremap gV V`]
vnoremap D y'>p

noremap gy "*y
noremap gY "*y$
noremap gp "*p
noremap gP "*P

if has('nvim')
  setglobal mousescroll=ver:3,hor:0
else
  noremap <ScrollWheelLeft> <Nop>
  noremap <ScrollWheelRight> <Nop>
  inoremap <ScrollWheelLeft> <Nop>
  inoremap <ScrollWheelRight> <Nop>
endif

nnoremap <expr> j (&wrap && v:count == 0) ? 'gj' : 'j'
nnoremap <expr> k (&wrap && v:count == 0) ? 'gk' : 'k'
vnoremap <expr> j (&wrap && v:count == 0 && mode() !=# 'V') ? 'gj' : 'j'
vnoremap <expr> k (&wrap && v:count == 0 && mode() !=# 'V') ? 'gk' : 'k'

nnoremap <silent> <C-W>.
      \ :<C-U>if v:count && exists('*FugitiveGitDir') && len(FugitiveGitDir())<Bar>
      \   execute 'Glcd'<Bar>
      \ elseif v:count == 0 && exists(':Plcd')<Bar>
      \   execute 'Plcd'<Bar>
      \ elseif exists(':bcd')<Bar>
      \   execute 'bcd %:h'<Bar>
      \ else<Bar>
      \   execute 'lcd %:h'<Bar>
      \ endif<Bar>
      \ <CR>
nmap cd <C-W>.

cnoremap %% <C-R>=expand('%:h').'/'<CR>
nmap <Leader>e :<C-U>edit %%
nmap <Leader>s :<C-U>split %%
nmap <Leader>v :<C-U>vsplit %%
nmap <Leader>t :<C-U>tabedit %%
nmap <Leader>r :<C-U>read %%
nmap <Leader>w :<C-U>write %%

nmap <expr> - line('.') == 1 ? ':edit %%<CR>' : '-'

" Given this situation:
"     user.fo|o!
" When entering <C-]> to go to the `foo!` tag, for some reason it acts as if
" the cursor is on `user` and goes to the `user` tag.
"
" To fix this, use `<cword>` to select the word under the cursor and go to it
" directly.
nnoremap <C-]> :tag <C-R>=expand('<cword>')<CR><CR>
nnoremap <C-W><C-]> :stag <C-R>=expand('<cword>')<CR><CR>
nnoremap <C-W>] :stag <C-R>=expand('<cword>')<CR><CR>
nnoremap <C-W>} :ptag <C-R>=expand('<cword>')<CR><CR>

" Originally from: https://github.com/tpope/vim-rsi
inoremap <expr> <C-E> col('.') > strlen(getline('.')) ? "\<C-E>" : "\<End>"
inoremap <C-A> <Esc>I
cnoremap <C-A> <Home>

augroup t_gui
  autocmd!
  autocmd GUIEnter * setglobal
        \ icon
        \ lines=45
        \ columns=86
        \ guioptions=
        \ visualbell
        \ t_vb=
augroup END

augroup t_textwidth
  autocmd!
  autocmd FileType * if !&textwidth | setlocal textwidth=80 | endif
augroup END

augroup t_list
  autocmd!
  autocmd FileType *
        \ if !&previewwindow && index(['', 'acwrite'], &buftype) >= 0 |
        \   setlocal list |
        \ else |
        \   setlocal nolist |
        \ endif
augroup END

augroup t_number
  autocmd!
  autocmd FileType *
        \ if !&previewwindow && index(['', 'acwrite', 'nowrite'], &buftype) >= 0 |
        \   setlocal number |
        \ else |
        \   setlocal nonumber |
        \ endif
augroup END

augroup t_filetypes
  autocmd!
  autocmd BufReadPost *.mdc setfiletype markdown
  autocmd BufReadPost gitconfig,.gitconfig.local setfiletype gitconfig
  autocmd BufReadPost patch-* setfiletype diff
  autocmd BufReadPost psqlrc,.psqlrc setfiletype sql
  autocmd BufReadPost vintrc,.vintrc setfiletype yaml
augroup END

augroup t_openbsd
  autocmd!
  autocmd FileType c,cpp setlocal
        \ cindent
        \ cinoptions=:0,t0,+4,(4
        \ complete+=i
        \ indentkeys=0{,0},0),:,0#,!^F,o,O,e
        \ listchars=tab:\ \ ,trail:-,extends:>,precedes:<,nbsp:+
        \ noexpandtab
        \ shiftwidth=8
        \ tabstop=8
augroup END

let g:bundler_edit_commands = 0
let g:ruby_indent_block_style = 'do'

augroup t_ruby
  autocmd!
  autocmd FileType ruby setlocal comments=:#\<Space> iskeyword+=?,!,=
  autocmd Syntax ruby syntax region rubySorbetSig start='sig {' end='}'
  autocmd Syntax ruby syntax region rubySorbetSig start='sig do' end="\<end\>"
  autocmd Syntax ruby hi def link rubySorbetSig Comment
augroup END

augroup t_qf
  autocmd!
  autocmd FileType qf setlocal nobuflisted
  autocmd FileType qf nnoremap <buffer> - -
augroup END

augroup t_markdown
  autocmd!
  autocmd FileType markdown setlocal
        \ expandtab
        \ linebreak
        \ shiftwidth=2
        \ spell
        \ textwidth=0
        \ wrap
augroup END

" Originally from:
" https://gist.github.com/romainl/5b2cfb2b81f02d44e1d90b74ef555e31
function! s:ccr()
  if getcmdtype() !=# ':'
    return "\<CR>"
  endif
  let cmdline = getcmdline()
  let filter_stub = '\v\C^((filt|filte|filter) .+ )*'
  let range_stub = '\v\C^((\d+|\.|\%)?,?(\$|\d+|\.)?)*'
  command! -bar Z silent setglobal more|delcommand Z

  if cmdline =~# filter_stub . '(ls|files|buffers)>'
    return "\<CR>:buffer\<Space>"
  elseif cmdline =~# '\v\C/(#|nu|num|numb|numbe|number)$'
    return "\<CR>:"
  elseif cmdline =~# filter_stub . '(old|oldfiles)'
    setglobal nomore
    return "\<CR>:Z|edit #<"
  elseif cmdline =~# '\C^changes'
    setglobal nomore
    return "\<CR>:Z|normal! g;\<S-Left>"
  elseif cmdline =~# filter_stub . '(ju|jumps)'
    setglobal nomore
    return "\<CR>:Z|normal! \<C-O>\<S-Left>"
  elseif cmdline =~# filter_stub . 'marks'
    return "\<CR>:normal! `"
  elseif cmdline =~# '\v\C^(undol|undolist)'
    return "\<CR>:undo\<Space>"
  elseif cmdline =~# filter_stub . '(cli|clis|clist)>'
    return "\<CR>:silent cc\<Space>"
  elseif cmdline =~# filter_stub . '(lli|llist)'
    return "\<CR>:silent ll\<Space>"
  elseif cmdline =~# range_stub . '(il|ilist)\s.*'
    return "\<CR>:" .
          \ matchlist(cmdline, range_stub)[0] .
          \ "ijump\<Space>" .
          \ split(cmdline, ' ')[1] .
          \ "\<S-Left>\<Left>\<Space>"
  elseif cmdline =~# range_stub . '(dli|dlist)\s.*'
    return "\<CR>:" .
          \ matchlist(cmdline, range_stub)[0] .
          \ "djump\<Space>" .
          \ split(cmdline, ' ')[1] .
          \ "\<S-Left>\<Left>\<Space>"
  elseif has('nvim') && cmdline =~# '^\(term\|terminal\)\>'
    return "\<C-U>aboveleft " . cmdline . "\<CR>"
  else
    return "\<CR>"
  endif
endfunction

cnoremap <script> <expr> <CR> <SID>ccr()

nmap [I :ilist /<C-R>=expand('<cword>')<CR><CR>
nmap ]I :.,$ilist /<C-R>=expand('<cword>')<CR><CR>
if !has('nvim')
  nmap [D :dlist /<C-R>=expand('<cword>')<CR><CR>
  nmap ]D :.,$dlist /<C-R>=expand('<cword>')<CR><CR>
endif

nmap <Space>b :ls<CR>

" Originally from:
" https://github.com/tpope/dotfiles/blob/c31d6515e126ce2e52dbb11a7b01f4ac4cc2bd0c/.vimrc#L214
function! s:ncr()
  if len(getcmdwintype())
    return "\<CR>"
  endif

  if &buftype ==# 'quickfix'
    return "\<CR>"
  endif

  if &buftype !=# 'terminal'
    return ":\025confirm\<Space>" . (v:count ? 'write' : 'update') . "\<CR>"
  endif

  if exists('*jobwait') && jobwait([&channel], 0)[0] == -1
    return ":normal! i\<CR>"
  endif

  if &modified
    return ":normal! i\<CR>"
  endif

  return "\<CR>"
endfunction
nmap <silent> <script> <expr> <CR> <SID>ncr()

if exists('&termwinkey')
  tmap <script> <SID>: <C-W>:
  tmap <script> <C-\>: <C-W>:
elseif exists(':tmap')
  tmap <script> <SID>: <C-\><C-N>:
  tmap <script> <C-\>: <C-\><C-N>:
endif

let s:mod = (has('mac') && has('gui_running')) ? 'D' : 'M'
for s:i in range(1, 9)
  execute 'noremap <' . s:mod . '-' . s:i . '> <C-\><C-N>' . s:i . 'gt'
  execute 'noremap! <' . s:mod . '-' . s:i . '> <C-\><C-N>' . s:i . 'gt'
  if exists(':tmap')
    execute 'tmap <' . s:mod . '-' . s:i . '> <SID>:' . s:i . 'tabnext<CR>'
  endif
endfor
unlet! s:i

for s:i in range(1, 9)
  silent! execute 'set <M-' . s:i . ">=\<Esc>" . s:i
endfor
unlet! s:i

if exists(':tnoremap')
  tnoremap <S-Space> <Space>
endif

if exists('##CursorHold')
  augroup t_release_swapfiles
    autocmd!
    autocmd CursorHold,BufWritePost,BufReadPost,BufLeave *
          \ if isdirectory(expand('<amatch>:h')) |
          \   let &l:swapfile = &modified |
          \ endif
  augroup END
endif

augroup t_write_on_focus_lost
  autocmd!
  autocmd FocusLost * silent! update
augroup END

augroup t_resize
  autocmd!
  autocmd VimResized * if &equalalways | wincmd = | endif
augroup END

" :cd, :lcd, :tcd, and :bcd with tab-completion that supports the &cdpath.
"
" Inspired by Tim Pope's scriptease.vim[1] and its' scriptease#complete
"
" [1]: https://github.com/tpope/vim-scriptease
function! s:cd_complete(A, L, P) abort
  let pattern = substitute(a:A, '/\|\/', '*/', 'g') . '*'
  if &cdpath =~# '^,,'
    let cdpaths = getcwd() . ',' . &cdpath
  else
    let cdpaths = &cdpath
  endif
  let found = {}
  for glob in split(cdpaths, ',')
    for path in map(split(glob(glob), "\n"), 'fnamemodify(v:val, ":p")')
      let matches = split(glob(path . '/' . pattern), "\n")
      call filter(matches, 'isdirectory(v:val)')
      call map(matches, 'fnamemodify(v:val, ":p")[strlen(path)+1:-1]')
      for match in matches
        let found[match] = 1
      endfor
    endfor
  endfor
  return sort(keys(found))
endfunction

command! -bar -nargs=1 -complete=customlist,s:cd_complete Cd cd <args>
command! -bar -nargs=1 -complete=customlist,s:cd_complete Lcd lcd <args>
command! -bar -nargs=1 -complete=customlist,s:cd_complete Tcd tcd <args>
if exists(':bcd') == 2
  command! -bar -nargs=1 -complete=customlist,s:cd_complete Bcd bcd <args>
endif

function! TKnfmt(...) abort
  return { 'command': 'knfmt -s' }
endfunction

silent! call ale#fix#registry#Add('knfmt', 'TKnfmt', ['c'], 'knfmt for c')

let g:ale_fixers_explicit = 1
let g:ale_hover_cursor = 0
let g:ale_lint_on_enter = 0
let g:ale_lint_on_filetype_changed = 0
let g:ale_lint_on_insert_leave = 0
let g:ale_lint_on_save = 0
let g:ale_lint_on_text_changed = 0
let g:ale_linters_explicit = 1
let g:ale_open_list = 1
let g:ale_set_signs = 0
let g:ale_set_quickfix = 0
let g:ale_virtualtext_cursor = 0

let g:ale_lua_stylua_options = '--config-path ~/.stylua.toml'
let g:ale_sh_shfmt_options = '--indent 2 --case-indent'
let g:ale_sql_pgformatter_options = '--spaces 2 --comma-break --wrap-limit 80'

let g:ale_fixers = { '*': ['trim_whitespace'] }
let g:ale_fixers.c = ['knfmt']
let g:ale_fixers.json = ['jq']
let g:ale_fixers.lua = ['stylua']
let g:ale_fixers.ruby = ['standardrb', 'rubocop', 'sorbet']
let g:ale_fixers.sh = ['shfmt']
let g:ale_fixers.sql = ['pgformatter']
let g:ale_fixers.typescript = ['biome', 'eslint']

let g:ale_linters = {}
let g:ale_linters.markdown = ['mdl']
let g:ale_linters.ruby = ['standardrb', 'rubocop', 'sorbet']
let g:ale_linters.sh = ['shellcheck']
let g:ale_linters.typescript = ['biome', 'eslint', 'tsserver']
let g:ale_linters.vim = ['vint']

let g:ale_fixers.typescriptreact = g:ale_fixers.typescript
let g:ale_linters.typescriptreact = g:ale_linters.typescript

nmap `=<CR> <Plug>(ale_fix)
nmap `== <Plug>(ale_lint)
nmap `=? <Plug>(ale_hover)

" Skip copilot.vim's default `npx` launch, which every Vim start blocks on
" while another holds the shared npx install lock.
if executable('copilot-language-server')
  let g:copilot_command = 'copilot-language-server'
endif

let s:dispatch_compilers = {
      \ 'bin/rake': 'rake',
      \ 'bundle exec': '',
      \ 'minitest': 'rubyunit',
      \ 'npx': '',
      \ 'rake': 'rake',
      \ 'tc': 'tsc',
      \ 'yarn': '',
      \ }
let g:dispatch_compilers = get(g:, 'dispatch_compilers', {})
call extend(g:dispatch_compilers, s:dispatch_compilers, 'keep')

augroup t_dispatch
  autocmd!
  autocmd BufReadPost *
        \ if getline(1) =~# '^#!' |
        \   let b:dispatch = matchstr(
        \     getline(1),
        \     '#!\%(/usr/bin/env \+\)\=\zs.*'
        \    ) . ' %:S' |
        \   let b:start = '-wait=always ' . b:dispatch |
        \ endif

  autocmd BufReadPost *
        \ if filereadable('bin/console') |
        \   let b:start = 'bin/console' |
        \ endif

  autocmd FileType ruby let b:start = 'irb -r %:p:S'
  autocmd FileType ruby
        \ if expand('%') =~# '_test\.rb$' || expand('%') =~# 'test_.*\.rb$' |
        \   let b:dispatch = get(
        \     b:,
        \     'dispatch',
        \     "minitest %:S`=v:lnum ? ':'.v:lnum : ''`",
        \   ) |
        \ elseif expand('%') =~# '_spec\.rb$' |
        \   let b:dispatch = get(
        \     b:,
        \     'dispatch',
        \     "rspec %:S`=v:lnum ? ':'.v:lnum : ''`",
        \   ) |
        \ elseif !exists('b:dispatch') |
        \   let b:dispatch = 'ruby -wc %:S' |
        \ endif

  autocmd BufReadPost *hammerspoon/*.lua
        \ let b:dispatch = 'hs -q %:p:S' |
        \ let b:start = 'hs'

  autocmd BufWritePost *hammerspoon/*.lua
        \ silent! execute 'hs -c "hs.reload()"'
augroup END

let g:fugitive_dynamic_colors = 0
let g:fugitive_legacy_commands = 0

noremap g<CR> :Git<CR>
noremap g<Space> :Git<Space>

" Claim CTRL-N/CTRL-P so fugitive skips its deprecated buffer-local maps
" Reference https://github.com/tpope/vim-fugitive/commit/f3e92c7721505a59738db15e3e80bc5ccff08e36
nnoremap <C-p> <C-p>
nnoremap <C-n> <C-n>

augroup t_git
  autocmd!
  autocmd FileType gitcommit setlocal shiftwidth=2 spell
augroup END

if executable('fzf')
  if isdirectory($HOME . '/.fzf/')
    setglobal runtimepath+=$HOME/.fzf/
  elseif isdirectory('/opt/homebrew/opt/fzf')
    setglobal runtimepath+=/opt/homebrew/opt/fzf
  endif

  nnoremap <Space><Space> :FZFFiles<CR>
  nnoremap <Space>] :FZFTags<CR>
  nnoremap <Space>g :FZFRG<CR>
  nnoremap <Space>l :FZFBLines<CR>
endif

let g:fzf_vim = {}
let g:fzf_vim.command_prefix = 'FZF'
let g:fzf_vim.preview_window = []
let g:fzf_action = {
      \ 'ctrl-s': 'split',
      \ 'ctrl-t': 'tab split',
      \ 'ctrl-v': 'vsplit',
      \ }
let g:fzf_layout = { 'down': '40%' }

augroup t_fzf
  autocmd!
  autocmd FileType help
        \ if executable('fzf') |
        \   nnoremap <buffer> <Space>] :FZFHelptags<CR> |
        \ endif
  autocmd FileType fzf
        \ setglobal laststatus=0 noshowmode noruler
        \ |
        \ autocmd BufLeave <buffer> setglobal laststatus=2 showmode ruler
augroup END

let g:rails_vim_enter = 0
let g:rails_projections = {}
let g:rails_projections['spec/*_spec.rb'] = {
      \ 'dispatch': "rspec spec/{}_spec.rb`=v:lnum ? ':' . v:lnum : ''`",
      \ }
let g:rails_projections['test/*_test.rb'] = {
      \ 'dispatch': "rails test test/{}_test.rb`=v:lnum ? ':' . v:lnum : ''`",
      \ }

let g:projectionist_vim_enter = 0
let g:projectionist_heuristics = {}
let g:projectionist_heuristics['.git/'] = {
      \ 'TODO.md': { 'command': 'todo' },
      \ }
let g:projectionist_heuristics['Makefile'] = {
      \ '*.c': { 'alternate': '{}.h' },
      \ '*.h': { 'alternate': '{}.c' },
      \ }
let g:projectionist_heuristics['tsconfig.json'] = {
      \ '*': { 'make': 'yarn tc' },
      \ '*.ts': {
      \   'alternate': ['{}.test.ts', '{}.test.tsx'],
      \   'start': '-wait=always npx tsc --watch --noEmit',
      \   'dispatch': 'npx tsc --noEmit',
      \ },
      \ '*.test.ts': { 'alternate': ['{}.ts', '{}.tsx'] },
      \ '*.tsx': {
      \   'alternate': ['{}.test.tsx', '{}.test.ts'],
      \   'start': '-wait=always npx tsc --watch --noEmit',
      \   'dispatch': 'npx tsc --noEmit',
      \ },
      \ '*.test.tsx': { 'alternate': ['{}.tsx', '{}.ts'] },
      \ }
let g:projectionist_heuristics['vitest.config.ts'] = {
      \ '*.ts':  { 'dispatch': 'yarn vitest run {}.test.ts' },
      \ '*.tsx': { 'dispatch': 'yarn vitest run {}.test.tsx' },
      \ '*.test.ts': {
      \   'dispatch': "yarn vitest run {file}`=v:lnum ? ':' . v:lnum : ''`",
      \ },
      \ '*.test.tsx': {
      \   'dispatch': "yarn vitest run {file}`=v:lnum ? ':' . v:lnum : ''`",
      \ },
      \ }
let g:projectionist_heuristics['jest.config.js'] = {
      \ '*.ts':  { 'dispatch': 'yarn jest {}.test.ts' },
      \ '*.tsx': { 'dispatch': 'yarn jest {}.test.tsx' },
      \ '*.test.ts':  { 'dispatch': 'yarn jest {file}' },
      \ '*.test.tsx': { 'dispatch': 'yarn jest {file}' },
      \ }

let g:splitjoin_trailing_comma = 1
let g:splitjoin_ruby_hanging_args = 0
let g:splitjoin_ruby_curly_braces = 0
let g:splitjoin_ruby_options_as_arguments = 1

function! s:try(cmd, default)
  if exists(':' . a:cmd) && !v:count
    let tick = b:changedtick
    execute a:cmd
    if tick == b:changedtick
      execute 'normal! ' . a:default
    endif
  else
    execute 'normal! ' . v:count . a:default
  endif
endfunction

nnoremap <silent> gJ :<C-U>call <SID>try('SplitjoinJoin', 'gJ')<CR>
nnoremap <silent> J :<C-U>call <SID>try('SplitjoinJoin', 'J')<CR>
nnoremap <silent> gS :<C-U>call <SID>try('SplitjoinSplit', 'S')<CR>
nnoremap <silent> S :<C-U>call <SID>try('SplitjoinSplit', 'S')<CR>
nnoremap <silent> r<CR> :<C-U>call <SID>try('SplitjoinSplit', "r\015")<CR>

let g:surround_{char2nr('#')} = "#{\<CR>}"

if has('nvim')
  function! s:restore_surround_ctrl_s()
    if len(maparg('<Plug>Isurround', 'i'))
      imap <C-S> <Plug>Isurround
    endif
  endfunction

  " Unimpaired maps [C and ]C, shadowing the 0.13 multicursor motions.
  function! s:restore_multicursor_motions()
    if exists('v:cascading')
      silent! nunmap [C
      silent! nunmap ]C
    endif
  endfunction

  augroup t_restore_surround_ctrl_s
    autocmd!
    autocmd VimEnter * call s:restore_surround_ctrl_s()
  augroup END

  augroup t_restore_multicursor_motions
    autocmd!
    autocmd VimEnter * call s:restore_multicursor_motions()
  augroup END
endif

if exists(':E') != 2
  command! -nargs=* -complete=dir E Explore <args>
endif

augroup t_obsession
  autocmd!
  autocmd VimEnter * nested
        \ if (
        \   argc() == 1 &&
        \   argv(0) =~# '/$' &&
        \   empty(v:this_session) &&
        \   !&modified &&
        \   filereadable(argv(0) . 'Session.vim')
        \ ) |
        \   bwipe |
        \   execute 'source' fnameescape(argv(0) . 'Session.vim') |
        \ elseif (
        \   !argc() &&
        \   empty(v:this_session) &&
        \   !&modified &&
        \   filereadable('Session.vim')
        \ ) |
        \   source Session.vim |
        \ endif
augroup END

nnoremap <Space>r :<C-U>source $MYVIMRC
      \ <Bar>filetype detect
      \ <Bar>doautocmd VimEnter -<CR>

nnoremap <Space>e :<C-U>confirm edit<CR>

if executable('doas')
  command! DoasWrite :execute 'silent! write !doas tee % > /dev/null'
endif

nmap <script> <Plug>(unimpaired-enable)g  :<C-U>setlocal signcolumn=auto<CR>
nmap <script> <Plug>(unimpaired-disable)g :<C-U>setlocal signcolumn=no<CR>
nmap <script> <Plug>(unimpaired-toggle)g
      \ :<C-U>setlocal signcolumn=<C-R>=&signcolumn ==# "no" ? "auto" : "no"<CR><CR>

" Reference https://github.com/tpope/vim-unimpaired/pull/242
nnoremap [ot :<C-U>setlocal colorcolumn=+1<CR>
nnoremap ]ot :<C-U>setlocal colorcolumn=<CR>
nnoremap yot :<C-U>setlocal colorcolumn=<C-R>=empty(&colorcolumn) ? "+1" : ""<CR><CR>

" Reference https://github.com/tpope/vim-fugitive/issues/2441
if exists(':Browse') != 2
  if !has('nvim')
    silent! runtime plugin/openPlugin.vim
  endif
  if exists(':Open') == 2
    command! -nargs=1 Browse execute 'Open' escape(<q-args>, '%#')
  elseif has('mac')
    command! -nargs=1 Browse silent execute '!open ' . shellescape(<q-args>, 1) | redraw!
  else
    command! -nargs=1 Browse echomsg <q-args>
  endif
endif

let g:netrw_banner = 0

function! s:colorscheme()
  if len(get(g:, 'colors_name', ''))
    hi Todo cterm=underline gui=underline term=underline ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
  endif
endfunction

augroup t_colorscheme
  autocmd!
  autocmd ColorScheme * call <SID>colorscheme()
augroup END

" ecru.vim
" Copyright 2025 Teo Ljungberg
" ISC license
"
" We do not set g:colors_name to the name of the colorscheme - 'ecru', as that
" will make vim(1), and mvim(1) specifically, to try to lookup colors/ecru.vim
" in vim's &runtimepath.

highlight clear

if exists('g:colors_name')
  let g:colors_name = ''
endif

hi ColorColumn term=NONE cterm=NONE gui=NONE ctermfg=15 ctermbg=0 guifg=#FDF6E3 guibg=#073642
hi Comment term=italic cterm=italic gui=italic ctermfg=14 ctermbg=NONE guifg=#93A1A1 guibg=NONE
hi Conceal term=italic cterm=italic gui=italic ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi Constant term=italic cterm=italic gui=italic ctermfg=NONE guifg=NONE
hi CopilotSuggestion term=NONE cterm=NONE gui=NONE ctermfg=14 ctermbg=NONE guifg=#93A1A1 guibg=NONE
hi CurSearch term=reverse cterm=reverse gui=reverse ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi CursorColumn term=NONE cterm=NONE gui=NONE ctermfg=15 ctermbg=0 guifg=#FDF6E3 guibg=#073642
hi CursorLine term=underline cterm=underline gui=underline ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi CursorLineNr term=italic,bold cterm=italic,bold gui=italic,bold ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi Delimiter term=NONE cterm=NONE gui=NONE ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi DiffAdd term=bold cterm=bold gui=bold ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi DiffChange term=NONE cterm=NONE gui=NONE ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi DiffDelete term=NONE cterm=NONE gui=NONE ctermfg=14 ctermbg=NONE guifg=#93A1A1 guibg=NONE
hi DiffText term=italic cterm=italic gui=italic ctermfg=15 ctermbg=0 guifg=#FDF6E3 guibg=#073642
hi Directory term=bold cterm=bold gui=bold ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi EndOfBuffer term=italic cterm=italic gui=italic ctermfg=14 ctermbg=NONE guifg=#93A1A1 guibg=NONE
hi Error term=underline,bold cterm=underline,bold gui=underline,bold ctermbg=NONE ctermfg=NONE guibg=NONE guifg=NONE
hi ErrorMsg term=bold,reverse cterm=bold,reverse gui=bold,reverse ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi FoldColumn term=NONE cterm=NONE gui=NONE ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi Folded term=italic cterm=italic gui=italic ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi Function term=bold,italic cterm=bold,italic gui=bold,italic ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi Identifier term=bold cterm=bold gui=bold ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi Ignore term=NONE cterm=NONE gui=NONE ctermfg=14 ctermbg=NONE guifg=#93A1A1 guibg=NONE
hi LineNr term=italic cterm=italic gui=italic ctermfg=14 ctermbg=NONE guifg=#93A1A1 guibg=NONE
hi MatchParen term=underline cterm=underline gui=underline ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi ModeMsg term=bold cterm=bold gui=bold ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi MoreMsg term=bold cterm=bold gui=bold ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi NonText term=italic cterm=italic gui=italic ctermfg=14 ctermbg=NONE guifg=#93A1A1 guibg=NONE
hi Normal term=NONE cterm=NONE gui=NONE ctermfg=NONE ctermbg=NONE guifg=#073642 guibg=#FDF6E3
hi NormalFloat term=NONE cterm=NONE gui=NONE ctermfg=NONE ctermbg=NONE guifg=NONE guibg=#FDF6E3
hi Operator term=bold cterm=bold gui=bold ctermfg=NONE guifg=NONE
hi Pmenu term=NONE cterm=NONE gui=NONE ctermfg=NONE ctermbg=NONE guifg=#073642 guibg=#FDF6E3
hi PmenuSbar term=NONE cterm=NONE gui=NONE ctermfg=NONE ctermbg=NONE guifg=#073642 guibg=#FDF6E3
hi PmenuSel term=NONE cterm=NONE gui=NONE ctermfg=15 ctermbg=0 guifg=#FDF6E3 guibg=#073642
hi PmenuThumb term=NONE cterm=NONE gui=NONE ctermfg=15 ctermbg=0 guifg=#FDF6E3 guibg=#073642
hi PreProc term=bold cterm=bold gui=bold ctermfg=NONE guifg=NONE
hi Question term=bold cterm=bold gui=bold ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi QuickFixLine term=bold,underline cterm=bold,underline gui=bold,underline ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi Repeat term=bold cterm=bold gui=bold ctermfg=NONE guifg=NONE
hi Search term=NONE cterm=NONE gui=NONE ctermfg=NONE ctermbg=7 guifg=#073642 guibg=#BBB5A2
hi SignColumn term=italic cterm=italic gui=italic ctermfg=14 ctermbg=NONE guifg=#93A1A1 guibg=NONE
hi Special term=NONE cterm=NONE gui=NONE ctermfg=NONE guifg=NONE
hi SpecialComment term=italic cterm=italic gui=italic ctermfg=14 ctermbg=NONE guifg=#93A1A1 guibg=NONE
hi SpecialKey term=italic cterm=italic gui=italic ctermfg=14 ctermbg=NONE guifg=#93A1A1 guibg=NONE
hi SpellBad term=underline cterm=underline gui=underline ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE guisp=NONE
hi SpellCap term=underline cterm=underline gui=underline ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE guisp=NONE
hi SpellLocal term=underline cterm=underline gui=underline ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE guisp=NONE
hi SpellRare term=underline cterm=underline gui=underline ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE guisp=NONE
hi Statement term=bold cterm=bold gui=bold ctermfg=NONE guifg=NONE
hi StatusLine term=bold cterm=bold gui=bold ctermfg=15 ctermbg=0 guifg=#FDF6E3 guibg=#073642
hi StatusLineNC term=underline cterm=underline gui=underline ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi StatusLineTerm term=bold cterm=bold gui=bold ctermfg=15 ctermbg=0 guifg=#FDF6E3 guibg=#073642
hi StatusLineTermNC term=underline cterm=underline gui=underline ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi String term=italic cterm=italic gui=italic ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi TabLine term=underline cterm=underline gui=underline ctermfg=0 ctermbg=NONE guifg=#073642 guibg=#FDF6E3
hi TabLineFill term=underline cterm=underline gui=underline ctermfg=NONE ctermbg=NONE guifg=NONE guibg=#FDF6E3
hi TabLineSel term=bold,underline cterm=bold,underline gui=bold,underline ctermfg=15 ctermbg=0 guifg=#FDF6E3 guibg=#073642
hi Terminal term=NONE cterm=NONE gui=NONE ctermfg=NONE ctermbg=NONE guifg=#073642 guibg=#FDF6E3
hi Title term=bold cterm=bold gui=bold ctermfg=NONE guifg=NONE
hi Todo term=underline cterm=underline gui=underline ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi Type term=bold,italic cterm=bold,italic gui=bold,italic ctermfg=NONE guifg=NONE
hi Underlined term=underline cterm=underline gui=underline ctermfg=NONE guifg=NONE
hi VertSplit term=NONE cterm=NONE gui=NONE ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi Visual term=NONE cterm=NONE gui=NONE ctermfg=15 ctermbg=0 guifg=#FDF6E3 guibg=#073642
hi WarningMsg term=reverse cterm=reverse gui=reverse ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi Whitespace term=italic cterm=italic gui=italic ctermfg=14 ctermbg=NONE guifg=#93A1A1 guibg=NONE
hi WildMenu term=bold cterm=bold gui=bold ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi WinBar term=bold cterm=bold gui=bold ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi WinBarNC term=bold cterm=bold gui=bold ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi diffAdded term=bold cterm=bold gui=bold ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi diffChanged term=NONE cterm=NONE gui=NONE ctermfg=NONE ctermbg=NONE guifg=NONE guibg=NONE
hi diffRemoved term=NONE cterm=NONE gui=NONE ctermfg=14 ctermbg=NONE guifg=#93A1A1 guibg=NONE

doautocmd <nomodeline> ColorScheme ecru

if filereadable($HOME . '/.vimrc.local')
  source ~/.vimrc.local
endif

if filereadable('.git/safe/../../.vimrc.local')
  source .vimrc.local
endif
