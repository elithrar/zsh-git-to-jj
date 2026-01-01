# git-to-jj.plugin.zsh
# A ZSH plugin for learning jj commands based on your git workflow
#
# Modes:
#   fyi (default): Shows the jj equivalent, then runs the git command
#   rewrite: Rewrites the git command to jj, requiring another <enter> to execute

#--------------------------------------------------------------------#
# Global Configuration Variables                                     #
#--------------------------------------------------------------------#

# Mode: fyi or rewrite (use typeset -g for proper scoping)
(( ! ${+GIT_TO_JJ_MODE} )) && typeset -g GIT_TO_JJ_MODE=fyi

# Color for "fyi" output (dark grey)
typeset -g _GIT_TO_JJ_COLOR=$'\033[90m'
typeset -g _GIT_TO_JJ_RESET=$'\033[0m'

#--------------------------------------------------------------------#
# Git Alias Expansion (oh-my-zsh git plugin compatibility)           #
#--------------------------------------------------------------------#

# Expands common git aliases to their full commands
_git_to_jj_expand_alias() {
    emulate -L zsh
    local cmd="$1"
    local first_word="${cmd%% *}"
    local rest=""
    [[ "$cmd" == *" "* ]] && rest=" ${cmd#* }"
    
    case "$first_word" in
        # Status
        gst)   print -r -- "git status$rest" ;;
        gss)   print -r -- "git status --short$rest" ;;
        gsb)   print -r -- "git status --short --branch$rest" ;;
        # Add
        ga)    print -r -- "git add$rest" ;;
        gaa)   print -r -- "git add --all$rest" ;;
        gapa)  print -r -- "git add --patch$rest" ;;
        # Commit
        gc)    print -r -- "git commit --verbose$rest" ;;
        'gc!') print -r -- "git commit --verbose --amend$rest" ;;
        gca)   print -r -- "git commit --verbose --all$rest" ;;
        'gca!') print -r -- "git commit --verbose --all --amend$rest" ;;
        gcam)  print -r -- "git commit --all --message$rest" ;;
        gcmsg) print -r -- "git commit --message$rest" ;;
        # Diff
        gd)    print -r -- "git diff$rest" ;;
        gds)   print -r -- "git diff --staged$rest" ;;
        gdca)  print -r -- "git diff --cached$rest" ;;
        # Checkout/Switch
        gco)   print -r -- "git checkout$rest" ;;
        gcb)   print -r -- "git checkout -b$rest" ;;
        gcm)   print -r -- "git checkout main$rest" ;;
        gsw)   print -r -- "git switch$rest" ;;
        gswc)  print -r -- "git switch --create$rest" ;;
        # Branch
        gb)    print -r -- "git branch$rest" ;;
        gba)   print -r -- "git branch --all$rest" ;;
        gbd)   print -r -- "git branch --delete$rest" ;;
        gbD)   print -r -- "git branch --delete --force$rest" ;;
        # Push/Pull/Fetch
        gp)    print -r -- "git push$rest" ;;
        gpf)   print -r -- "git push --force-with-lease$rest" ;;
        gpsup) print -r -- "git push --set-upstream origin HEAD$rest" ;;
        gl)    print -r -- "git pull$rest" ;;
        gpr)   print -r -- "git pull --rebase$rest" ;;
        gf)    print -r -- "git fetch$rest" ;;
        gfa)   print -r -- "git fetch --all --tags --prune$rest" ;;
        gfo)   print -r -- "git fetch origin$rest" ;;
        # Log
        glog)  print -r -- "git log --oneline --decorate --graph$rest" ;;
        gloga) print -r -- "git log --oneline --decorate --graph --all$rest" ;;
        glo)   print -r -- "git log --oneline --decorate$rest" ;;
        glg)   print -r -- "git log --stat$rest" ;;
        # Rebase
        grb)   print -r -- "git rebase$rest" ;;
        grba)  print -r -- "git rebase --abort$rest" ;;
        grbc)  print -r -- "git rebase --continue$rest" ;;
        grbi)  print -r -- "git rebase --interactive$rest" ;;
        grbm)  print -r -- "git rebase main$rest" ;;
        # Reset
        grh)   print -r -- "git reset$rest" ;;
        grhh)  print -r -- "git reset --hard$rest" ;;
        grhs)  print -r -- "git reset --soft$rest" ;;
        # Stash
        gsta)  print -r -- "git stash push$rest" ;;
        gstp)  print -r -- "git stash pop$rest" ;;
        gstaa) print -r -- "git stash apply$rest" ;;
        gstl)  print -r -- "git stash list$rest" ;;
        # Restore
        grs)   print -r -- "git restore$rest" ;;
        grst)  print -r -- "git restore --staged$rest" ;;
        # Cherry-pick
        gcp)   print -r -- "git cherry-pick$rest" ;;
        # Merge
        gm)    print -r -- "git merge$rest" ;;
        gma)   print -r -- "git merge --abort$rest" ;;
        # Revert
        grev)  print -r -- "git revert$rest" ;;
        # Show
        gsh)   print -r -- "git show$rest" ;;
        # Blame
        gbl)   print -r -- "git blame -w$rest" ;;
        # Clone
        gcl)   print -r -- "git clone --recurse-submodules$rest" ;;
        # Remote
        gr)    print -r -- "git remote$rest" ;;
        gra)   print -r -- "git remote add$rest" ;;
        grv)   print -r -- "git remote --verbose$rest" ;;
        # Shorthand g for git
        g)     print -r -- "git$rest" ;;
        # Not an alias - return as-is
        *)     print -r -- "$cmd" ;;
    esac
}

#--------------------------------------------------------------------#
# Git to JJ Command Mapping                                          #
#--------------------------------------------------------------------#

# Translates a git command to its jj equivalent
# Returns the jj command via stdout, or empty string if no mapping exists
_git_to_jj_translate() {
    emulate -L zsh
    local full_cmd="$1"
    
    # Extract the git subcommand and arguments
    local git_args="${full_cmd#git }"
    local git_subcmd="${git_args%% *}"
    local git_rest=""
    [[ "$git_args" == *" "* ]] && git_rest="${git_args#* }"
    
    case "$git_subcmd" in
        # --- Repository Setup ---
        init)
            echo "jj git init"
            ;;
        clone)
            # git clone <source> [destination] -> jj git clone <source> [destination]
            echo "jj git clone $git_rest"
            ;;
            
        # --- Remote Operations ---
        fetch)
            # git fetch [remote] -> jj git fetch [--remote <remote>]
            if [[ -n "$git_rest" ]]; then
                echo "jj git fetch --remote $git_rest"
            else
                echo "jj git fetch"
            fi
            ;;
        pull)
            # git pull -> jj git fetch + jj rebase -d main@origin (conceptually)
            # Simplified: just show the fetch equivalent
            echo "jj git fetch  # then: jj rebase -d main@origin"
            ;;
        push)
            _git_to_jj_translate_push "$git_rest"
            ;;
        remote)
            # git remote add <name> <url> -> jj git remote add <name> <url>
            echo "jj git remote $git_rest"
            ;;
            
        # --- Status & Diff ---
        status|st)
            echo "jj st"
            ;;
        diff)
            _git_to_jj_translate_diff "$git_rest"
            ;;
        show)
            # git show [revision] -> jj show [revision]
            if [[ -n "$git_rest" ]]; then
                echo "jj show $git_rest"
            else
                echo "jj show"
            fi
            ;;
        log)
            _git_to_jj_translate_log "$git_rest"
            ;;
        blame)
            # git blame <file> -> jj file annotate <file>
            echo "jj file annotate $git_rest"
            ;;
            
        # --- Working with Changes ---
        add)
            # git add is automatic in jj
            if [[ "$git_rest" == "-p" || "$git_rest" == "--patch" ]]; then
                echo "# jj has no staging area - changes are automatic"
            else
                echo "# jj has no staging area - changes are automatic"
            fi
            ;;
        commit)
            _git_to_jj_translate_commit "$git_rest"
            ;;
        stash)
            # git stash -> jj new @- (WIP stays in @-)
            if [[ -z "$git_rest" || "$git_rest" == "push" ]]; then
                echo "jj new @-  # WIP stays in previous commit"
            elif [[ "$git_rest" == "pop" || "$git_rest" == "apply" ]]; then
                echo "jj edit <stashed-change>  # find with: jj log"
            else
                echo ""
            fi
            ;;
        restore)
            # git restore <paths> -> jj restore <paths>
            echo "jj restore $git_rest"
            ;;
            
        # --- Reset Operations ---
        reset)
            _git_to_jj_translate_reset "$git_rest"
            ;;
            
        # --- Branching (Bookmarks in jj) ---
        branch)
            _git_to_jj_translate_branch "$git_rest"
            ;;
        checkout|co)
            _git_to_jj_translate_checkout "$git_rest"
            ;;
        switch)
            _git_to_jj_translate_switch "$git_rest"
            ;;
            
        # --- Merging & Rebasing ---
        merge)
            # git merge A -> jj new @ A
            echo "jj new @ $git_rest"
            ;;
        rebase)
            _git_to_jj_translate_rebase "$git_rest"
            ;;
        cherry-pick)
            # git cherry-pick <commit> -> jj duplicate <commit>
            echo "jj duplicate $git_rest"
            ;;
        revert)
            # git revert <revision> -> jj backout -r <revision>
            echo "jj backout -r $git_rest"
            ;;
            
        # --- Other ---
        rm)
            # git rm <file> -> rm <file> (jj tracks automatically)
            if [[ "$git_rest" == "--cached "* ]]; then
                local file="${git_rest#--cached }"
                echo "jj file untrack $file"
            else
                echo "rm $git_rest  # jj tracks deletions automatically"
            fi
            ;;
        ls-files)
            echo "jj file list"
            ;;
        rev-parse)
            if [[ "$git_rest" == "--show-toplevel" ]]; then
                echo "jj workspace root"
            else
                echo ""
            fi
            ;;
        grep)
            echo "rg --no-require-git $git_rest  # or: grep $git_rest \$(jj file list)"
            ;;
            
        # --- Unknown command ---
        *)
            echo ""
            ;;
    esac
}

# Helper: translate git push variants
_git_to_jj_translate_push() {
    local args="$1"
    
    if [[ -z "$args" ]]; then
        echo "jj git push"
    elif [[ "$args" == "--all"* ]]; then
        echo "jj git push --all"
    elif [[ "$args" == "-u "* || "$args" == "--set-upstream "* ]]; then
        # git push -u origin branch -> jj git push -b branch
        local rest="${args#-u }"
        rest="${rest#--set-upstream }"
        local remote="${rest%% *}"
        local bookmark="${rest#* }"
        echo "jj git push -b $bookmark"
    else
        # git push origin branch -> jj git push -b branch --remote origin
        local remote="${args%% *}"
        local bookmark="${args#* }"
        if [[ "$remote" == "$bookmark" ]]; then
            echo "jj git push --remote $remote"
        else
            echo "jj git push -b $bookmark --remote $remote"
        fi
    fi
}

# Helper: translate git diff variants
_git_to_jj_translate_diff() {
    local args="$1"
    
    if [[ -z "$args" ]]; then
        echo "jj diff"
    elif [[ "$args" == "HEAD" ]]; then
        echo "jj diff"
    elif [[ "$args" == "--staged" || "$args" == "--cached" ]]; then
        echo "jj diff  # no staging area in jj"
    else
        # Could be comparing revisions
        echo "jj diff --from $args"
    fi
}

# Helper: translate git log variants
_git_to_jj_translate_log() {
    local args="$1"
    
    if [[ -z "$args" ]]; then
        echo "jj log"
    elif [[ "$args" == *"--oneline"* && "$args" == *"--graph"* ]]; then
        if [[ "$args" == *"--all"* ]]; then
            echo "jj log -r 'all()'"
        else
            echo "jj log"
        fi
    elif [[ "$args" == *"-G "* ]]; then
        # git log -G <pattern> -> jj log -r 'diff_contains(<pattern>)'
        local pattern="${args#*-G }"
        pattern="${pattern%% *}"
        echo "jj log -r 'diff_contains(\"$pattern\")'"
    else
        echo "jj log"
    fi
}

# Helper: translate git commit variants
_git_to_jj_translate_commit() {
    local args="$1"
    
    if [[ -z "$args" || "$args" == "-a" || "$args" == "-a "* ]]; then
        # git commit -a -> jj commit
        if [[ "$args" == *"-m "* ]]; then
            local msg="${args#*-m }"
            # Handle quoted message
            if [[ "$msg" == \"* ]]; then
                msg="${msg#\"}"
                msg="${msg%%\"*}"
            elif [[ "$msg" == \'* ]]; then
                msg="${msg#\'}"
                msg="${msg%%\'*}"
            else
                msg="${msg%% *}"
            fi
            echo "jj commit -m \"$msg\""
        else
            echo "jj commit"
        fi
    elif [[ "$args" == "--amend"* ]]; then
        if [[ "$args" == "--amend --only"* || "$args" == "--amend -o"* ]]; then
            # Amend only the message
            echo "jj describe"
        elif [[ "$args" == *"-m "* ]]; then
            local msg="${args#*-m }"
            if [[ "$msg" == \"* ]]; then
                msg="${msg#\"}"
                msg="${msg%%\"*}"
            elif [[ "$msg" == \'* ]]; then
                msg="${msg#\'}"
                msg="${msg%%\'*}"
            fi
            echo "jj describe -m \"$msg\"  # or: jj squash"
        else
            echo "jj squash  # or: jj describe"
        fi
    elif [[ "$args" == "-m "* ]]; then
        local msg="${args#-m }"
        if [[ "$msg" == \"* ]]; then
            msg="${msg#\"}"
            msg="${msg%%\"*}"
        elif [[ "$msg" == \'* ]]; then
            msg="${msg#\'}"
            msg="${msg%%\'*}"
        fi
        echo "jj commit -m \"$msg\""
    else
        echo "jj commit"
    fi
}

# Helper: translate git reset variants
_git_to_jj_translate_reset() {
    local args="$1"
    
    if [[ "$args" == "--hard"* ]]; then
        if [[ "$args" == *"HEAD~"* || "$args" == *"HEAD^"* ]]; then
            echo "jj abandon"
        else
            echo "jj restore  # or: jj abandon"
        fi
    elif [[ "$args" == "--soft"* ]]; then
        if [[ "$args" == *"HEAD~"* || "$args" == *"HEAD^"* ]]; then
            echo "jj squash --from @-"
        else
            echo "jj squash"
        fi
    elif [[ -z "$args" ]]; then
        echo "jj restore  # jj has no staging area"
    else
        echo "jj restore"
    fi
}

# Helper: translate git branch variants
_git_to_jj_translate_branch() {
    local args="$1"
    
    if [[ -z "$args" ]]; then
        echo "jj bookmark list"
    elif [[ "$args" == "-a" || "$args" == "--all" ]]; then
        echo "jj bookmark list --all"
    elif [[ "$args" == "-d "* || "$args" == "--delete "* ]]; then
        local name="${args#-d }"
        name="${name#--delete }"
        echo "jj bookmark delete $name"
    elif [[ "$args" == "-D "* ]]; then
        local name="${args#-D }"
        echo "jj bookmark delete $name"
    elif [[ "$args" == "-m "* || "$args" == "--move "* ]]; then
        local rest="${args#-m }"
        rest="${rest#--move }"
        echo "jj bookmark rename $rest"
    elif [[ "$args" == "-f "* || "$args" == "--force "* ]]; then
        local rest="${args#-f }"
        rest="${rest#--force }"
        local name="${rest%% *}"
        local rev="${rest#* }"
        if [[ "$name" == "$rev" ]]; then
            echo "jj bookmark move $name --allow-backwards"
        else
            echo "jj bookmark move $name --to $rev --allow-backwards"
        fi
    else
        # git branch <name> [revision] -> jj bookmark create <name> [-r revision]
        local name="${args%% *}"
        local rev="${args#* }"
        if [[ "$name" == "$rev" ]]; then
            echo "jj bookmark create $name"
        else
            echo "jj bookmark create $name -r $rev"
        fi
    fi
}

# Helper: translate git checkout variants
_git_to_jj_translate_checkout() {
    local args="$1"
    
    if [[ "$args" == "-b "* ]]; then
        # git checkout -b <name> [base] -> jj new [base] && jj bookmark create <name> -r @-
        local rest="${args#-b }"
        local name="${rest%% *}"
        local base="${rest#* }"
        if [[ "$name" == "$base" ]]; then
            echo "jj new && jj bookmark create $name -r @-"
        else
            echo "jj new $base && jj bookmark create $name -r @-"
        fi
    elif [[ "$args" == "-- "* ]]; then
        # git checkout -- <paths> -> jj restore <paths>
        local paths="${args#-- }"
        echo "jj restore $paths"
    elif [[ "$args" == "HEAD -- "* ]]; then
        local paths="${args#HEAD -- }"
        echo "jj restore $paths"
    else
        # git checkout <ref> -> jj new <ref>
        echo "jj new $args"
    fi
}

# Helper: translate git switch variants
_git_to_jj_translate_switch() {
    local args="$1"
    
    if [[ "$args" == "-c "* || "$args" == "--create "* ]]; then
        # git switch -c <name> [base] -> jj new [base] && jj bookmark create <name> -r @-
        local rest="${args#-c }"
        rest="${rest#--create }"
        local name="${rest%% *}"
        local base="${rest#* }"
        if [[ "$name" == "$base" ]]; then
            echo "jj new && jj bookmark create $name -r @-"
        else
            echo "jj new $base && jj bookmark create $name -r @-"
        fi
    else
        # git switch <branch> -> jj new <branch>
        echo "jj new $args"
    fi
}

# Helper: translate git rebase variants
_git_to_jj_translate_rebase() {
    local args="$1"
    
    if [[ "$args" == "-i"* ]]; then
        echo "# jj doesn't need interactive rebase - use jj squash, jj split, jj rebase -r"
    elif [[ "$args" == "--onto "* ]]; then
        # git rebase --onto <new-base> <old-base> -> jj rebase -s <old-base> -d <new-base>
        local rest="${args#--onto }"
        local new_base="${rest%% *}"
        local old_base="${rest#* }"
        old_base="${old_base%% *}"
        echo "jj rebase -s $old_base -d $new_base"
    elif [[ -n "$args" ]]; then
        # git rebase <upstream> -> jj rebase -d <upstream>
        echo "jj rebase -d $args"
    else
        echo "jj rebase"
    fi
}

#--------------------------------------------------------------------#
# ZLE Widget Functions                                               #
#--------------------------------------------------------------------#

# Check if the current buffer is a git command (including oh-my-zsh aliases)
_git_to_jj_is_git_cmd() {
    [[ "$BUFFER" == "git "* || "$BUFFER" == "git" ]] && return 0
    
    # Check for known git aliases
    local first_word="${BUFFER%% *}"
    case "$first_word" in
        g|ga|gaa|gapa|gb|gba|gbd|gbD|gbl|gc|'gc!'|gca|'gca!'|gcam|gcb|gcl|gcm|gcmsg|gco|gcp|gd|gdca|gds|gf|gfa|gfo|gl|glog|gloga|glo|glg|gm|gma|gp|gpf|gpsup|gpr|gr|gra|grv|grb|grba|grbc|grbi|grbm|grev|grh|grhh|grhs|grs|grst|gsh|gss|gsb|gst|gsta|gstaa|gstl|gstp|gsw|gswc)
            return 0
            ;;
    esac
    return 1
}

# FYI mode: show jj equivalent, then run the git command
_git_to_jj_widget_fyi() {
    emulate -L zsh
    
    if _git_to_jj_is_git_cmd; then
        local expanded_cmd jj_cmd
        expanded_cmd="$(_git_to_jj_expand_alias "$BUFFER")"
        jj_cmd="$(_git_to_jj_translate "$expanded_cmd")"
        
        # Print newline first so output appears below the command
        print
        if [[ -n "$jj_cmd" ]]; then
            print -r -- "${_GIT_TO_JJ_COLOR}jj equivalent: ${jj_cmd}${_GIT_TO_JJ_RESET}"
        else
            print -r -- "${_GIT_TO_JJ_COLOR}git-to-jj doesn't know this one!${_GIT_TO_JJ_RESET}"
        fi
    fi
    
    # Call the builtin accept-line
    zle .accept-line
}

# Rewrite mode: replace git command with jj equivalent
_git_to_jj_widget_rewrite() {
    emulate -L zsh
    
    if _git_to_jj_is_git_cmd; then
        local expanded_cmd jj_cmd
        expanded_cmd="$(_git_to_jj_expand_alias "$BUFFER")"
        jj_cmd="$(_git_to_jj_translate "$expanded_cmd")"
        
        if [[ -n "$jj_cmd" ]]; then
            # Check if this is a comment-only translation
            if [[ "$jj_cmd" == "# "* ]]; then
                print
                print -r -- "${_GIT_TO_JJ_COLOR}${jj_cmd}${_GIT_TO_JJ_RESET}"
                zle .accept-line
                return
            fi
            
            # Replace the buffer with the jj command
            BUFFER="$jj_cmd"
            CURSOR=${#BUFFER}
            zle redisplay
            return
        else
            print
            print -r -- "${_GIT_TO_JJ_COLOR}git-to-jj doesn't know this one!${_GIT_TO_JJ_RESET}"
        fi
    fi
    
    zle .accept-line
}

# Main accept-line widget that delegates based on mode
_git_to_jj_accept_line() {
    case "$GIT_TO_JJ_MODE" in
        rewrite) _git_to_jj_widget_rewrite ;;
        fyi|*)   _git_to_jj_widget_fyi ;;
    esac
}

#--------------------------------------------------------------------#
# Widget Binding                                                     #
#--------------------------------------------------------------------#

_git_to_jj_bind_widget() {
    # Register our widget (zle .accept-line always calls the builtin)
    zle -N accept-line _git_to_jj_accept_line
}

#--------------------------------------------------------------------#
# Public API                                                         #
#--------------------------------------------------------------------#

# Convenience function to switch modes
git-to-jj-mode() {
    if [[ -n "$1" ]]; then
        case "$1" in
            fyi|rewrite)
                GIT_TO_JJ_MODE="$1"
                print "git-to-jj mode set to: $GIT_TO_JJ_MODE"
                ;;
            *)
                print "Unknown mode: $1" >&2
                print "Available modes: fyi, rewrite" >&2
                return 1
                ;;
        esac
    else
        print "Current mode: $GIT_TO_JJ_MODE"
        print "Available modes: fyi, rewrite"
    fi
}

#--------------------------------------------------------------------#
# Initialization                                                     #
#--------------------------------------------------------------------#

# Bind the widget (safe to call multiple times)
_git_to_jj_bind_widget
