" ==============================================================================
" CORE SETTINGS (Vim & Neovim compatibility)
" ==============================================================================

" Disable vi compatibility (Neovim does this by default)
if &compatible
    set nocompatible
endif

" Enable filetype detection, plugins, and indentation
if !(exists('g:did_load_filetypes') && exists('g:did_load_ftplugin') && exists('g:did_indent_on'))
    filetype plugin indent on
endif

" Enable syntax highlighting
if has('syntax') && !exists('g:syntax_on')
    syntax enable
endif

" Enable true color if supported
if has('termguicolors')
    set termguicolors
endif

" Allow bright colors without bold on limited color terminals
if &t_Co == 8 && $TERM !~# '^Eterm'
    set t_Co=16
endif

" Leader keys
let mapleader="\<space>"
"let maplocalleader="\<space>"

if !has('nvim')
    set encoding=utf-8
    set backspace=indent,eol,start
    set ruler
    set history=1000
    set tabpagemax=50
    set nrformats-=octal
    set langnoremap
endif

" ==============================================================================
" UI & DISPLAY
" ==============================================================================

set number
set relativenumber
" yes (not auto): keep the column always present so gitsigns + diagnostic signs
" appearing/disappearing don't shift the text horizontally.
set signcolumn=yes

set cursorline
set cursorlineopt=both
set mouse=n

" Show invisible characters
set list
set listchars=tab:❘-,trail:·,extends:»,precedes:«,nbsp:×

" Scroll offsets
set scrolloff=3

set sidescrolloff=3
set display=lastline

" Remove mode display (statusline handles it)
set noshowmode
" Conceal options (markdown opts into conceallevel=2 via FormatOptions augroup)
set conceallevel=0
set concealcursor=

" Visual guides
set textwidth=80
set colorcolumn=80

" Splits and windows
set splitright
set splitbelow
set confirm
set hidden

" minimal status line
set laststatus=2

" ui.lua is handling or other statusline plugins, so this is just a fallback
"function! StatuslineMode()
"    let l:m = mode()
"    if     l:m ==# 'n'  | return 'NORMAL'
"    elseif l:m ==# 'i'  | return 'INSERT'
"    elseif l:m ==# 'v'  | return 'VISUAL'
"    elseif l:m ==# 'V'  | return 'V-LINE'
"    elseif l:m ==# "\<C-v>" | return 'V-BLOCK'
"
"    elseif l:m ==# 'R'  | return 'REPLACE'
"    elseif l:m ==# 'c'  | return 'COMMAND'
"    elseif l:m ==# 't'  | return 'TERMINAL'
"    else                 | return toupper(l:m)
"    endif
"endfunction
"
"set statusline=
"set statusline+=\ %{StatuslineMode()}        " mode
"set statusline+=\ │\ %f                       " file path
"set statusline+=\ %m%r%h%w                    " modified/readonly/help/preview
"set statusline+=%=                             " right-align
"set statusline+=\ %{&filetype!=#''?&filetype:'none'}
"set statusline+=\ │\ %{&fileencoding?&fileencoding:&encoding}
"set statusline+=\ │\ %l:%c\ (%p%%)\

" ==============================================================================
" BEHAVIOR & EDITING
" ==============================================================================

" Clipboard
if has("unnamedplus")
    set clipboard=unnamedplus
else
    set clipboard=unnamed
endif

" Persist file changes
set nobackup
set swapfile

set undofile
if !has('nvim')
    " Ensure the directory exists first: mkdir -p ~/.vim/undodir
    set undodir=~/.vim/undodir
endif

" Search settings
set hlsearch
set incsearch
set ignorecase
set smartcase

" Performance tweaks
set updatetime=250
" timeoutlen: leave room for multi-key chords (kj, gbd, ]h, <C-q>q, leader seqs).
" ttimeoutlen kept tiny so <Esc> and terminal key codes stay instant.
set timeoutlen=400
set ttimeoutlen=10

" Formatting
set nowrap
" not takeing effect when nowrap
"set linebreak
"set breakindent

" Indentation (Fixed)
set tabstop=4
set shiftwidth=4
set softtabstop=4
set expandtab
" autoindent (not smartindent): filetype indent + treesitter own real
" indentation; smartindent is a legacy C-ish heuristic that force-dedents
" comment lines to column 0 and fights those providers.
set autoindent

" Spelling (enabled per-filetype for prose only; see FormatOptions augroup)
set nospell
set spelllang=en
" set spelllang+=bg

" Command-line
set showcmd
set wildmenu
set wildmode=longest:full,full
set noerrorbells
set novisualbell
set showmatch

" Completion options
set complete+=kspell

set completeopt=longest,menuone
if !has('nvim')
    set omnifunc=syntaxcomplete#Complete
endif
set shortmess+=c

set autoread
augroup AutoRead
    autocmd!
    autocmd FocusGained,BufEnter * silent! checktime
augroup END

set foldmethod=indent
set foldlevelstart=99       " start with all folds open
set foldnestmax=5
nnoremap <leader>z za

" ==============================================================================
" AUTOCOMMANDS
" ==============================================================================

augroup FormatOptions
    autocmd!
    " Runs after ftplugin, so it wins over filetype defaults
    autocmd FileType * setlocal fo-=o fo+=r
    " Additional prose-friendly flags for text-like filetypes
    autocmd FileType text,markdown,gitcommit setlocal fo+=b fo+=1 fo+=p
    " Spell-check prose only (keeps code buffers quiet)
    autocmd FileType text,markdown,gitcommit setlocal spell
    " Conceal markup in markdown only
    autocmd FileType markdown setlocal conceallevel=2
augroup END

if !has('nvim')
    " When using nvim likley also has a formatting plugin as well
    " which handles this even as fallback

    function! StripTrailingWhitespace()
        " Trim trailing spaces on save (Simplified and optimized)
        let l:save = winsaveview()
        keeppatterns %s/\s\+$//e
        call winrestview(l:save)
    endfunction

    augroup TrimBlanks
        autocmd!
        autocmd BufWritePre * if &modifiable && !&binary && &filetype != '' | call StripTrailingWhitespace() | endif
    augroup END
endif

augroup RestoreCursor
    autocmd!
    autocmd BufReadPost *
        \ if line("'\"") >= 1 && line("'\"") <= line("$") && &ft !~# 'commit'
        \ |   silent! exe "normal! g`\""
        \ | endif
augroup END

" ==============================================================================
" MAPPINGS & CUSTOM FUNCTIONS
" ==============================================================================

" Clear search highlight
nnoremap <Esc> :nohlsearch<cr>
if maparg('<C-l>', 'n') ==# ''
    nnoremap <C-l> :nohlsearch<C-R>=has('diff')?'<Bar>diffupdate':''<CR><CR><C-L>
endif

" Keep the cursor centered while navigating (zv opens just enough folds)
nnoremap n nzzzv
nnoremap N Nzzzv
nnoremap <C-d> <C-d>zz
nnoremap <C-u> <C-u>zz

" Join without moving the cursor to the join column
nnoremap J mzJ`z

function! SmartClose(force='')
    let l:bang = a:force

    " nvim-tree: use its own close API
    if &filetype ==# 'NvimTree'
        NvimTreeClose
        return
    endif


    " Special buffers: close window, or quit if last window
    if &buftype =~# 'help\|quickfix\|nofile\|terminal\|prompt'
        if winnr('$') == 1
            " Last window with a scratch/special buffer -- make a clean exit
            enew
            exec 'bdelete' . l:bang . ' #'
        else
            exec 'close' . l:bang

        endif

        return
    endif

    " Count real windows (exclude floating windows in Neovim)
    let l:wins = 0
    for w in range(1, winnr('$'))
        if has('nvim')
            let l:cfg = nvim_win_get_config(win_getid(w))
            if get(l:cfg, 'relative', '') == ''
                let l:wins += 1
            endif
        else
            let l:wins += 1
        endif
    endfor

    " Count listed buffers
    let l:bufs = len(filter(range(1, bufnr('$')), 'buflisted(v:val)'))

    if l:wins > 1

        " Multiple windows: close window only (buffer stays)
        exec 'close' . l:bang
    elseif l:bufs > 1
        " One window, multiple buffers: switch to prev then delete
        bprevious
        exec 'bdelete' . l:bang . ' #'
    else
        " One window, one buffer: quit vim
        exec 'quit' . l:bang
    endif
endfunction

nnoremap Zc :call SmartClose()<CR>
nnoremap ZC :call SmartClose('!')<CR>

" Write current file without quitting (ZZ without the quit).
" :update writes only if the buffer is modified -- same as ZZ's save half.
nnoremap ZW :update<cr>

" Add/remove blank lines around cursor line
nnoremap <leader>j m`o<esc>``
nnoremap <leader>k m`O<esc>``
nnoremap gj m`:keeppatterns +g/\m^\s*$/d<cr>``

nnoremap gk m`:keeppatterns -g/\m^\s*$/d<cr>``

" Better indent visual selection
xnoremap < <gv
xnoremap > >gv

" Paste without yanking
xnoremap p P

" Search & replace word under cursor; with no word there, a bare :%s/
nnoremap <expr> g/ empty(expand('<cword>')) ? ':%s/' : ':%s/<C-r><C-W>//c<left><left>'
xnoremap g/ y:%s/<C-r>0//c<left><left>

" Easy insert/append
nnoremap <expr> s 'i' . repeat(nr2char(getchar()), v:count1) . "\<Esc>"
nnoremap <expr> S 'a' . repeat(nr2char(getchar()), v:count1) . "\<Esc>"

" Toggle insert/paste/readonly
nnoremap ++ :set invpaste<cr>
nnoremap -- :set readonly!<cr>

" Remap esc key
inoremap kj <esc>l

" Buffer management
nnoremap gbd :bprevious<CR> :bdelete #<CR>
nnoremap gbl :ls<CR>
nnoremap gbb :ls<CR>:b
nnoremap gbf :tab sball<cr>
nnoremap gbn :vnew<CR>
nnoremap H :bprevious<cr>
nnoremap L :bnext<cr>

" Bulk buffer cleanup -- stay in nvim, free up the buffer list.
"   keep  = 1 -> keep the current buffer (close all others)
"   keep  = 0 -> drop to a fresh empty buffer (close everything)
"   force = 0 -> skip unsaved buffers (no data loss); 1 -> discard them
function! BufClean(keep, force) abort
    if !a:keep
        enew
    endif
    let l:current = bufnr('%')
    let l:kept = 0
    for b in filter(range(1, bufnr('$')), 'buflisted(v:val) && v:val != l:current')
        if !a:force && getbufvar(b, '&modified')
            let l:kept += 1
            continue
        endif
        exec 'bdelete' . (a:force ? '!' : '') . ' ' . b
    endfor
    if l:kept > 0
        echohl WarningMsg | echo l:kept . ' modified buffer(s) kept -- use the force variant to discard' | echohl None
    endif
endfunction

nnoremap gbo :call BufClean(1, 0)<CR>
nnoremap gbO :call BufClean(1, 1)<CR>
nnoremap gbD :call BufClean(0, 0)<CR>
nnoremap gbX :call BufClean(0, 1)<CR>

" Quit all of nvim (prompts about unsaved buffers instead of erroring)
nnoremap ZA :confirm qall<CR>

" Move selected line/block in visual mode
xnoremap J :m '>+1<CR>gv=gv
xnoremap K :m '<-2<CR>gv=gv

" Align vim command line with terminal maps
cnoremap <C-a> <Home>
cnoremap <C-e> <End>
cnoremap <C-b> <Left>
cnoremap <C-f> <Right>
cnoremap <M-b> <S-Left>
cnoremap <M-f> <S-Right>

" ==============================================================================
" QUICKFIX MANIPULATION (Fixed safety checks)
" ==============================================================================

if executable('rg')
    set grepprg=rg\ --vimgrep\ --smart-case
    set grepformat=%f:%l:%c:%m
elseif executable('ag')
    set grepprg=ag\ --vimgrep
    set grepformat=%f:%l:%c:%m
endif

" Grep into the quickfix list (synchronous)
command! -nargs=+ -complete=file Rg execute 'silent grep! <args>' | copen
nnoremap <leader>/ :Rg<Space>

" Grep the word under the cursor (normal) or the selection (visual) as written.
" The '.' path keeps rg from reading stdin.
function! s:GrepStar(text, whole) abort
    if empty(a:text) | return | endif
    let l:flags = a:whole ? '-w ' : ''
    execute 'silent grep! ' . l:flags . '-F -- ' . shellescape(a:text, 1) . ' .' | copen
endfunction
nnoremap <leader>* <cmd>call <SID>GrepStar(expand('<cword>'), 1)<cr>
xnoremap <leader>* :<C-u>call <SID>GrepStar(getline("'<")[col("'<") - 1 : col("'>") - 1], 0)<cr>

" --- Quickfix toggle ---
nnoremap <expr> gmo "<cmd>".(get(getqflist({"winid": 1}), "winid") != 0? "cclose" : "botright copen")."<cr>"

" --- Wrap-safe navigation (wraps around at boundaries) ---
nnoremap <expr> gmn '<cmd>' . (getqflist({'idx':0}).idx >= getqflist({'size':0}).size ? 'cfirst' : 'cnext') . '<cr>'
nnoremap <expr> gmp '<cmd>' . (getqflist({'idx':0}).idx <= 1 ? 'clast' : 'cprevious') . '<cr>'

" --- Quickfix history (cycle through past grep/make results) ---
nnoremap gm[ :colder<cr>
nnoremap gm] :cnewer<cr>

" --- Bulk edit: substitute in every listed file (:help quickfix-flow) ---
" Types  :cfdo %s/<word>//ge|up  with the cursor in the replacement slot,
" like g/ does for one buffer; the selection variant uses the yanked text.
nnoremap gms :cfdo %s/<C-r><C-w>//ge<Bar>up<Left><Left><Left><Left><Left><Left>
xnoremap gms y:cfdo %s/<C-r>0//ge<Bar>up<Left><Left><Left><Left><Left><Left>

" --- Entry manipulation ---
nnoremap gmr :call RemoveQuickfixEntry()<CR>
nnoremap gmd :call MarkQuickfixEntryDone()<CR>
nnoremap gmD :call UnmarkQuickfixEntryDone()<CR>
nnoremap gmR :call ClearDoneEntries()<CR>

function! RemoveQuickfixEntry()
    if &buftype != 'qf' | echo "Not in a quickfix window" | return | endif
    let qf = getqflist()
    let idx = line('.') - 1
    call remove(qf, idx)
    call setqflist(qf, 'r')
endfunction

function! MarkQuickfixEntryDone()
    if &buftype != 'qf' | echo "Not in a quickfix window" | return | endif
    let qf = getqflist()
    let idx = line('.') - 1
    if qf[idx].text !~ '^\[DONE\]'
        let qf[idx].text = '[DONE] ' . qf[idx].text
        call setqflist(qf, 'r')
    endif
    " Auto-advance to next entry
    if idx + 1 < len(qf)
        execute (idx + 2)

    endif
endfunction

function! UnmarkQuickfixEntryDone()
    if &buftype != 'qf' | echo "Not in a quickfix window" | return | endif
    let qf = getqflist()
    let idx = line('.') - 1
    if qf[idx].text =~ '^\[DONE\]\s\+'
        let qf[idx].text = substitute(qf[idx].text, '^\[DONE\]\s\+', '', '')
        call setqflist(qf, 'r')
    else
        echo "No [DONE] mark found on this entry."
    endif
endfunction


" Clear all [DONE] entries at once
function! ClearDoneEntries()
    if &buftype != 'qf' | echo "Not in a quickfix window" | return | endif

    let qf = filter(getqflist(), 'v:val.text !~ "^\\[DONE\\]"')
    call setqflist(qf, 'r')

    echo "Cleared " . (len(getqflist()) > 0 ? "done entries" : "all entries")

endfunction

" --- Quickfix window appearance ---
augroup QuickfixSettings
    autocmd!
    " Wrap long lines in quickfix
    autocmd FileType qf setlocal wrap
    " Auto-resize to content (max 10 lines)
    autocmd FileType qf execute min([line('$'), 10]) . 'wincmd _'
    " Easy close from inside qf
    autocmd FileType qf nnoremap <buffer> q :cclose<cr>
augroup END

" ==============================================================================
" DIFF MODE
" ==============================================================================

augroup DiffMappings
    autocmd!
    autocmd OptionSet diff call s:SetDiffMappings()
    " Also fire on VimEnter for vim -d invocations
    autocmd VimEnter * if &diff | call s:SetDiffMappings() | endif
augroup END

function! s:SetDiffMappings()
    if !&diff | return | endif
    set diffopt+=iwhiteeol
    " Put/get under <leader>d (the 'diff' group). Was gd*, which shadowed the
    " LSP `gd` (Go to Definition) prefix in LSP-attached diff buffers.
    " Mnemonics: p=put, o=obtain, u=undo, r=refresh.
    nnoremap <buffer> <leader>dp V:diffput<cr>
    nnoremap <buffer> <leader>do V:diffget<cr>
    xnoremap <buffer> <leader>dp <esc>gv:diffput<cr>
    xnoremap <buffer> <leader>do <esc>gv:diffget<cr>
    nnoremap <buffer> <leader>du :wincmd w<cr>:normal u<cr>:wincmd w<cr>
    nnoremap <buffer> <leader>dr :diffupdate<cr>
    nnoremap <leader>dq :diffoff! <bar> only<cr>
endfunction

function! DiffWithClipboard(mode)
    let l:ft = &filetype

    let l:clip_reg = has('unnamedplus') ? '+' : '*'
    " Capture clipboard BEFORE any yank
    let l:clip = getreg(l:clip_reg)

    if a:mode ==# 'visual'
        " Yank selection into named register z (bypasses clipboard)
        normal! gv"zy
        let l:sel = getreg('z')
        vnew
        setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted
        let &l:filetype = l:ft
        silent put =l:sel
        1delete _
        diffthis
    else
        diffthis
    endif

    " Clipboard buffer — uses saved content, not the register
    vnew
    setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted
    let &l:filetype = l:ft
    silent put =l:clip
    1delete _
    diffthis
endfunction

command! DiffClipboard call DiffWithClipboard('buffer')
command! DiffClipboardVisual call DiffWithClipboard('visual')

nnoremap <leader>dc :DiffClipboard<CR>
xnoremap <leader>dc :<C-u>DiffClipboardVisual<CR>
