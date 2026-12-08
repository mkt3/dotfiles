{ pkgs, ... }:
{
  programs.vim = {
    enable = true;
    defaultEditor = true;
    packageConfigurable = pkgs.vim;
    plugins = [ pkgs.vimPlugins.nord-vim ];
    settings = {
      background = "dark";
      expandtab = true;
      hidden = true;
      ignorecase = true;
      number = true;
      shiftwidth = 4;
      smartcase = true;
      tabstop = 4;
    };
    extraConfig = ''
      scriptencoding utf-8
      set encoding=utf-8

      " setting
      set fenc=utf-8
      set viminfo=
      set nobackup
      set noswapfile
      set autoread
      set showcmd
      set backspace=indent,eol,start
      set display=lastline
      set pumheight=10

      syntax enable
      set termguicolors
      colorscheme nord
      set cursorline
      "set cursorcolumn
      set virtualedit=onemore
      set smartindent
      set visualbell
      set showmatch
      set laststatus=2
      set wildmode=list:longest
      nnoremap j gj
      nnoremap k gk
      inoremap <silent> jj <ESC>
      inoremap <silent> <C-g> <ESC>

      set list listchars=tab:\▸\-

      set incsearch
      set wrapscan
      set hlsearch
      nmap <Esc><Esc> :nohlsearch<CR><Esc>

      cnoremap <expr> w!! getcmdtype() ==# ':' && getcmdline() ==# ""
            \ ? "execute 'write !sudo tee > /dev/null ' . shellescape(expand('%:p'), 1)"
            \ : 'w!!'
    '';
  };
}
