# Weekly check for newer upstream tags (or commits, for commit pins) of the
# pinned fish_plugins. The check runs in the background; its result is shown on
# the next shell start. A change to fish_plugins (update, pull) drops the result
# and checks again, so applied updates are not reported for the rest of the week.
status is-interactive; or return
type -q curl; or return
type -q git; or return

set -l cache (set -q XDG_CACHE_HOME; and echo $XDG_CACHE_HOME; or echo $HOME/.cache)/fish-plugin-updates
mkdir -p (dirname $cache)

# compared with the stamp (check start), so a change during a check counts too
set -l plugins (dirname (dirname (status --current-filename)))/fish_plugins
if test -f $cache.stamp; and test -n "$(find -H $plugins -newer $cache.stamp 2>/dev/null)"
    rm -f $cache $cache.stamp
end

if test -s $cache
    echo "fish plugin updates (bump fish_plugins, then fisher update):"
    string replace -r '^' '  ' <$cache
end

# find prints the file only when it is older than 7 days
if not test -f $cache.stamp; or test -n "$(find $cache.stamp -mtime +7)"
    touch $cache.stamp
    fish -c "fisher_outdated > $cache" >/dev/null 2>&1 &
    disown
end
