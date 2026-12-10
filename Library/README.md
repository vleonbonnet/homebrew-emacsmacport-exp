# Library

This directory for the shared code between formula versions.

## UrlResolver.rb

This file include two classes `UrlResolver` and
`CopyDownloadStrategy`.

`UrlResolver` a modification based on UrlResolver class from
d12frosted's
[emacs-plus](https://github.com/d12frosted/homebrew-emacs-plus):
https://github.com/d12frosted/homebrew-emacs-plus/blob/3e95d573d5f13aba7808193b66312b38a7c66851/Library/UrlResolver.rb

This class be used to support both brew installation and formula local
building(outside of brew tap).

`CopyDownloadStrategy` is the same as the one from emacs-plus:
https://github.com/d12frosted/homebrew-emacs-plus/blob/c8bb5ccf04f0360c668ade0d71b7a07becd1ddae/Library/EmacsBase.rb#L4

## Icons.rb

This file include the name and hash of all supported icons.

`UrlResolver#library_path` locates files in this directory, such as `emacs-app-sign`.

## emacs-app-sign

Shell script installed to the keg's `libexec` and run by the formulae's `post_install_steps`.  It re-signs `Emacs.app/Contents/MacOS/Emacs` ad-hoc with the bundle's `CFBundleIdentifier` (`org.gnu.Emacs`) instead of the linker's `temacs-<build uuid>` identifier.  macOS stores the Local Network privacy decision against the bundle identifier but the kernel enforces it against the process's signing identifier; without this, LAN connections from Emacs and its subprocesses fail with "No route to host" even when Local Network access is enabled for Emacs.  It also adds the `com.apple.security.get-task-allow` entitlement, so that a process of the same user can control Emacs without root, to save a core when it crashes or to debug it; any such process can then read and change the memory of Emacs.  Re-apply to the keg with `brew postinstall emacs-mac-exp@31`, or to a copied app with `$(brew --prefix emacs-mac-exp@31)/libexec/emacs-app-sign /Applications/Emacs.app`.
