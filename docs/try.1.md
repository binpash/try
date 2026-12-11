% TRY(1) try 0.2.1 | Do, or do not. There is no *try*.
% The PaSh Authors

# NAME

try - run a command in an overlay

# SYNOPSIS
| try [-ny] [-E PATTERN] [-I PATTERN] [-i PATH] [-N DIR] [-U PATH] [-L LOWER_DIRS] CMD [ARG ...]
| try summary [DIR]
| try commit [DIR]
| try explore
| try -v
| try -h

# DESCRIPTION

*try* lets you run a command inside an overlay without modifying the state of the filesystem.

While using *try* you can choose to commit the result to the filesystem or completely discard it without any side-effect to the main file system.

You can also choose your own shell when running *try*. *try* will run your command within your login shell by default; you can override this by setting the *TRY_SHELL* variable to the absolute path of a shell to use

## Flags

-n

: Don't commit or prompt for commit. Just return the overlay directory. Overrides -y.

-y

: Assume yes to all prompts. Overrides -n.

-v

: Show version information (and exit).

-h

: Show a usage message (and exit).

-x

: Prevent network access (by unsharing the network namespace).


## Options

-E *PATTERN*

: Exclude paths that match *PATTERN* on summary and commit. This option can be passed multiple times; the patterns given will be used in a pattern file passed to `grep -v`.

-I *PATTERN*

: Include only paths that match *PATTERN* on summary and commit. This option can be passed multiple times; the patterns given will be used in a pattern file passed to `grep`.

-i *PATH*

: Hide *PATH* inside the sandbox. Relative paths are resolved from the directory where *try* is invoked. This option can be passed multiple times.

-N *DIR*

: Specify *DIR* as the overlay directory (implies -n). The use of -N also implies that *DIR* already exists.

-U *PATH*

: Use the unionfs helper implementation defined in the *PATH* (e.g., mergerfs, unionfs-fuse) instead of the default.
This option is recommended in case OverlayFS fails.

-L *LOWER_DIRS*

: Specify a colon-separated list of directories to be used as lower directories for the overlay, formatted as "dir1:dir2:...:dirn" (implies -n).


## Subcommands

try summary *DIR*

: Show the summary for the overlay in *DIR*.

try commit *DIR*

: Commit the overlay in *DIR*.

try explore

: Run in interactive mode, i.e., start a shell in the overlay.

## Arguments

*CMD*

: Specifies the command to execute inside the overlay.

*ARG*

: The arguments of *CMD*.

## Helper programs

*try* uses these helpers, when installed, to speed up *try summary*, *try commit* and *-t*. They are not meant to be run directly.

try-summary *DIR*

: Print the changes recorded in the overlay upper directory *DIR*; used by *try summary*.

try-commit *DIR*

: Apply the changes recorded in the overlay upper directory *DIR* to the live filesystem; used by *try commit*.

try-parse-trace *FILE*

: Turn the strace(1) log in *FILE* into the ordered effects log written by *-t*.

# EXIT STATUS

0

: Command ran successfully.

1

: Consistency error/failure.

2

: Input or other internal error.

# EXAMPLES

The general workflow is to *try* a command before committing its results to your workspace.

To uncompress a gzip file, you can invoke *try* as follows

```
try gunzip file.txt.gz
```

By default, *try* will ask you to commit the changes made at the end of its execution.

```
Changes detected in the following files:

/tmp/tmp.0caZdxnHuR/upperdir/home/me/file.txt
/tmp/tmp.0caZdxnHuR/upperdir/home/me/file.txt.gz

Commit these changes? [y/N] y
```

Sometimes, you might want to pre-execute a command and commit its result at a later time. Invoking *try* with the -n flag will return the overlay directory, without committing the result.

```
try -n gunzip file.txt.gz
```

Alternatively, you can specify your own overlay directory as follows (note that *try_dir* already exists):

```
try -N try_dir gunzip file.txt.gz
```

To use multiple lower directories for overlay (by merging them), you can use the `-L` flag followed by a colon-separated list of directories. The directories on the left have higher precedence and can overwrite the directories on the right:

```
try -L /lowerdir1:/lowerdir2:/lowerdir3 gunzip file.txt.gz
```

You can inspect the changes made inside a given overlay directory:

```
try summary try_dir
```

You can also choose to commit the overlay directory contents:

```
try commit try_dir
```

# SEE ALSO

checkinstall(1), chroot(1), strace(1), unshare(1), mount_namespaces(7), namespaces(7), mount(8)

# BUGS

See
[https://github.com/binpash/try/issues](https://github.com/binpash/try/issues).

# LICENSE

Copyright (c) 2023 The PaSh Authors. MIT licensed.
