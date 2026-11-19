# board: quick abbreviations for the board checker (functions/board.fish). They
# live in conf.d so they exist on a fresh shell; % marks where the cursor lands.

abbr -a bds "board status"
abbr -a bdp "board peek"
abbr -a bdx "board context"
abbr -a bdc "board check"
abbr -a bdr "board render"
abbr -a bdi "board next-id"
abbr -a bdg --set-cursor "board move % doing"
abbr -a bdd --set-cursor 'board move % done --evidence ""'
abbr -a bdpr --set-cursor 'board move % pruned --reason ""'
abbr -a bdb --set-cursor 'board block % --reason "" --waiting-on '
abbr -a bdu --set-cursor 'board unblock % --why ""'
abbr -a bdn --set-cursor 'board note % ""'
abbr -a bdf --set-cursor 'board note % "fact: " --event finding'
abbr -a bda "board archive"
