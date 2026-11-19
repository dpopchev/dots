function __job_prompt
    # Job-control segment for the prompt: separate counts for running background
    # jobs (&) and stopped/suspended jobs (Ctrl-Z, the ones a bare `fg` resumes).
    # Stopped jobs are red-highlighted since it is easy to forget a suspended
    # process before closing the shell.
    #
    # Parses the `jobs` table (Job Group CPU State Command) once. This replaces a
    # `count (jobs -p)` that over-counted: `jobs -p` emits a "Process" header row
    # and lists one id PER PROCESS, so pipelines and the header both inflated it.
    set -l running 0
    set -l stopped 0

    for line in (jobs)
        # -m 4 keeps the command (which may contain spaces) intact as field 5.
        set -l cols (string split -m 4 \t -- $line)
        # Skip the header row.
        test "$cols[1]" = Job; and continue
        switch "$cols[4]"
            case stopped
                set stopped (math $stopped + 1)
            case '*'
                set running (math $running + 1)
        end
    end

    test (math $running + $stopped) -eq 0; and return

    # ASCII markers: & = backgrounded job, z = Ctrl-Z suspended (the fg target).
    set -l parts
    if test $running -gt 0
        set -a parts (set_color --bold magenta)"$running&"(set_color normal)
    end
    if test $stopped -gt 0
        set -a parts (set_color --bold red)"$stopped"z(set_color normal)
    end

    echo -n -s (string join ' ' $parts)" "
end
