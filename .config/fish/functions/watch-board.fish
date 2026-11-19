function watch-board --description 'Redraw the current board in place every N seconds (default 5) through board watch; `watch-board -n 2 --depth 1 --count 10` passes its flags through'
    # board watch (W-262) composes the checkout with its open worktrees, paints the frame without flicker and exits 0 on Ctrl-C; this function is only the fish front door, so the pane works from any subdirectory of the repository.
    board watch $argv
end
