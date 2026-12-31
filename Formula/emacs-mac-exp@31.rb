# Homebrew runs the post-install of a source build from the keg's copy of this
# file, which has no Library beside it, so that copy loads the tap's.
library = Pathname(__dir__).parent/"Library"
library = Tap.fetch("vleonbonnet", "emacsmacport-exp").path/"Library" unless library.directory?
require (library/"UrlResolver").to_s
require (library/"Icons").to_s

class EmacsMacExpAT31 < Formula
  desc "YAMAMOTO Mitsuharu's Mac port of GNU Emacs - jdtsmith experimental"
  homepage "https://www.gnu.org/software/emacs/"
  # Bumped for a formula-only change to build beside the running keg: Homebrew names a HEAD keg after its commit.
  revision 6
  version_scheme 1

  @url_resolver = UrlResolver.new(ENV["HOMEBREW_EMACS_MAC_MODE"] || "remote")
  class << self
    attr_accessor :url_resolver
  end

  head do
    revision_or_branch = if ENV["HOMEBREW_EMACS_MAC_31_REVISION"]
      { revision: ENV["HOMEBREW_EMACS_MAC_31_REVISION"] }
    else
      { branch: "emacs-mac-31" }
    end
    url "https://github.com/jdtsmith/emacs-mac.git", **revision_or_branch
  end
  option "without-modules", "Build without dynamic modules support"
  option "with-no-title-bars",
         "Build with a patch for no title bars on frames (not recommended to use with --HEAD option)"

  option "with-starter", "Build with a starter script to start emacs GUI from CLI"
  option "with-mac-metal", "use Metal framework in application-side double buffering (experimental)"
  option "with-xwidgets", "Build with xwidgets"
  option "with-unlimited-select", "Builds with unlimited select, which increases emacs's open file limit to 10000"
  option "with-optimization-flags", "Builds with gcc (llvm) optimization flags"
  option "without-native-compilation", "Build without native compilation"
  option "with-arc", "Build with Objective-C Automated Reference Counting (ARC)"
  option "without-underline-styles", "Build without support for all underline styles"
  option "without-swallow-exceptions-from-events-forwarded-to-nsapp",
         "Build without patch to swallow exceptions from events forwarded to NSApp"

  deprecated_option "with-native-comp" => "with-native-compilation"
  deprecated_option "without-native-comp" => "without-native-compilation"
  deprecated_option "icon-official" => "with-official-icon"
  deprecated_option "icon-modern" => "with-modern-icon"

  unless build.without? "native-compilation"
    # Native compilation links against gcc's libemutls_w at run time.
    depends_on "gcc"
    depends_on "libgccjit"
  end
  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "gnutls"
  depends_on "pkg-config"
  depends_on "texinfo"
  depends_on "librsvg" => :recommended
  depends_on "libxml2" => :recommended
  depends_on "tree-sitter" => :recommended
  depends_on "dbus" => :optional
  depends_on "glib" => :optional
  depends_on "imagemagick" => :optional

  if build.with? "underline-styles"
    patch do
      url (EmacsMacExpAT31.url_resolver.patch_url "emacs-mac-30-support-all-underline-styles"),
          using: CopyDownloadStrategy
      sha256 "76eaef76612bea835d1cb580377bdc1effecec78c3a87a19ae564ae2ae51e907"
    end
  end

  if build.with? "swallow-exceptions-from-events-forwarded-to-nsapp"
    patch do
      url (EmacsMacExpAT31.url_resolver.patch_url "emacs-31-Swallow-exceptions-from-events-forwarded-to-NSApp"),
          using: CopyDownloadStrategy
      sha256 "26bdb648418e80fa481b0796fe3891bef16467bdb33bd826d83809c06cdfaf8c"
    end
  end

  patch do
    url (EmacsMacExpAT31.url_resolver.patch_url "prefer-typo-ascender-descender-linegap"), using: CopyDownloadStrategy
    sha256 "318395d3869d3479da4593360bcb11a5df08b494b995287074d0d744ec562c17"
  end

  # string-glyph-split loops forever when the current buffer is shorter than the string.
  patch do
    url (EmacsMacExpAT31.url_resolver.patch_url "emacs-31-find-composition-string-limit"), using: CopyDownloadStrategy
    sha256 "837336b00908777ab8c37dc72de360d26b95f7f85e3c9b0728886e23f4538a2b"
  end

  # Entering full screen crashed Emacs when its frames have no title bar.
  # Written with an LLM, which emacs-mac refuses: keep it in this tap.
  patch do
    url (EmacsMacExpAT31.url_resolver.patch_url "emacs-31-keep-frame-of-view-out-of-window"), using: CopyDownloadStrategy
    sha256 "f55970ed0ca0d98db9d873bf156ce0f0d51c45136d1d9de29b48a53eab272610"
  end

  # Emacs hung instead of saving and exiting once its GUI thread had crashed.
  # Written with an LLM too: keep it in this tap.
  patch do
    url (EmacsMacExpAT31.url_resolver.patch_url "emacs-31-shut-down-without-crashed-gui-thread"), using: CopyDownloadStrategy
    sha256 "d5bac55351fa6f9be991f7ac0bb936e6cec1f93319db0468de320bc15200c6c9"
  end

  # icons
  ICONS_INFO_EXP.each do |icon, iconsha|
    option "with-#{icon}", "Using Emacs icon: #{icon}"
    next if build.without? icon

    resource icon do
      url (EmacsMacExpAT31.url_resolver.icon_url icon), using: CopyDownloadStrategy
      sha256 iconsha
    end
  end

  if build.with? "no-title-bars"
    # odie "--with-no-title-bars patch not supported on --HEAD" if build.head?
    patch do
      url (EmacsMacExpAT31.url_resolver.patch_url "emacs-26.2-rc1-mac-7.5-no-title-bar"), using: CopyDownloadStrategy
      sha256 "8319fd9568037c170f5990f608fb5bd82cd27346d1d605a83ac47d5a82da6066"
    end
  end

  # Emacs 32's incremental garbage collector, merged into this port, so that Emacs
  # no longer stops for seconds to collect.  It comes last because it is made on
  # top of the patches above.  Written with an LLM too: keep it in this tap.
  patch do
    url (EmacsMacExpAT31.url_resolver.patch_url "emacs-31-incremental-collector"), using: CopyDownloadStrategy
    sha256 "4fb0bfc9737fa97dd6231868086c10f078badd73e55152ab65f5afb650d5b0a9"
  end

  # The library of that collector, from the commit of GNU Emacs that was merged.
  # Its patch holds each step to its time limit, starts a full collection once
  # the heap grew by half, and replaces a clock that costs a system call.
  resource "mps" do
    url "https://github.com/emacs-mirror/emacs/archive/fff655d52fb3e7a735e03f49a11e54ce1e5bf674.tar.gz"
    sha256 "eb5c804cb63208744925e7398aa7e296196d5239f487be1bf0abd42f9604051f"
    patch do
      url (EmacsMacExpAT31.url_resolver.patch_url "emacs-31-incremental-collector-library"), using: CopyDownloadStrategy
      sha256 "7ef19baee07d535303d88860a9854664c2558484d57ee858f5aeaa1c5c54c91c"
    end
  end

  def install
    resource("mps").stage { (buildpath/"mps").install Dir["mps/*"] }

    # Self-contained: Emacs.app holds its Lisp, data, programs and native code
    # and finds them relative to itself, so a copy of the app reads nothing from
    # the keg, which can then be rebuilt or removed while the copy runs.
    args = [
      "--enable-locallisppath=#{HOMEBREW_PREFIX}/share/emacs/site-lisp",
      "--prefix=#{prefix}",
      "--with-mac",
      "--enable-mac-app=#{prefix}",
      "--enable-mac-self-contained",
      "--with-gnutls",
      "--with-mps",
    ]
    args << "--with-modules" if build.with? "modules"
    args << "--with-rsvg" if build.with? "rsvg"
    args << "--with-mac-metal" if build.with? "mac-metal"
    args << "--without-native-compilation" if build.without? "native-compilation"
    args << "--with-xwidgets" if build.with? "xwidgets"
    args << "--with-tree-sitter" if build.with? "tree-sitter"

    if build.with? "native-compilation"
      gcc_ver = Formula["gcc"].any_installed_version
      gcc_ver_major = gcc_ver.major
      ENV.append_to_cflags "-I#{Formula["libgccjit"].include}"
      ENV.append "LDFLAGS", "-L#{Formula["libgccjit"].lib}/gcc/#{gcc_ver_major}"

      if ENV.compiler != :llvm_clang
        ENV.append_to_cflags "-I#{Formula["gcc"].include}"
        ENV.append "LDFLAGS", "-L#{HOMEBREW_PREFIX}/lib/gcc/#{gcc_ver_major}"
      end
    end

    if build.with? "unlimited-select"
      ENV.append_to_cflags "-DFD_SETSIZE=10000"
      ENV.append_to_cflags "-D_DARWIN_UNLIMITED_SELECT"
    end

    if ENV.fetch("HOMEBREW_CCCFG", "").include?("D")
      inreplace "lisp/emacs-lisp/comp.el",
                /^\(defcustom native-comp-compiler-options nil/,
                "(defcustom native-comp-compiler-options '(\"-g\")"
    end

    if build.with? "optimization-flags"
      ENV.O3
      ENV.runtime_cpu_detection
    end

    # Debug info at the same optimization level, so lldb can read Lisp objects in
    # a crashed Emacs.  Superenv removes the build's own -g and adds one only in
    # debug-symbols mode, which also keeps the object files' absolute paths for
    # dsymutil.  It is set after the check above so that native compilation keeps
    # its options.
    if ENV.respond_to? :set_debug_symbols
      ENV.set_debug_symbols
    else
      ENV.append_to_cflags "-g"
    end

    ENV.append_to_cflags "-fobjc-arc" if build.with? "arc"

    icons_dir = buildpath/"mac/Emacs.app/Contents/Resources"
    ICONS_INFO_EXP.each do |icon,|
      next if build.without? icon

      rm "#{icons_dir}/Emacs.icns"
      resource(icon).stage do
        icons_dir.install Dir["*.icns*"].first => "Emacs.icns"
      end
    end

    system "./autogen.sh"
    system "./configure", *args
    system "make"
    system "make", "install"
    prefix.install "NEWS-mac"

    # codesign takes each directory in Contents/MacOS for a nested bundle and
    # refuses to sign the app, so the programs move to Resources, and links in
    # Contents/MacOS keep the paths Emacs looks them up by.
    contents_dir = prefix/"Emacs.app/Contents"
    %w[bin libexec].each do |dir|
      mv contents_dir/"MacOS"/dir, contents_dir/"Resources"
      (contents_dir/"MacOS").install_symlink contents_dir/"Resources"/dir
    end

    # The debug info stays in the object files, which go with the build tree.
    # dsymutil collects it into Emacs.dSYM, which lldb finds next to the
    # executable, and which copies of the app take along.  Signing seals it.
    exe = prefix/"Emacs.app/Contents/MacOS/Emacs"
    unless Utils.safe_popen_read("nm", "-ap", exe).include?(" OSO ")
      opoo "#{exe} has no debug map: the build did not compile with -g"
    end
    system "dsymutil", exe, "-o", "#{exe}.dSYM"

    # Link the app's programs, header and manual pages into the keg, for brew link.
    # The app locates its bundle from its executable's path, so bin/emacs runs
    # it through a script rather than a symlink.
    bin.install_symlink Dir[contents_dir/"MacOS/bin/*"]
    include.install_symlink contents_dir/"Resources/include/emacs-module.h"
    man1.install_symlink Dir[contents_dir/"Resources/man/man1/*"]
    program = build.with?("starter") ? "Emacs.sh" : "Emacs"
    (bin/"emacs").write <<~EOS
      #!/bin/bash
      exec #{prefix}/Emacs.app/Contents/MacOS/#{program} "$@"
    EOS

    # Run by post_install_steps; also usable on a copy in /Applications.
    libexec.mkpath
    cp EmacsMacExpAT31.url_resolver.library_path("emacs-app-sign"), libexec

    app_info = contents_dir/"Resources/info"
    (app_info/"dir").delete if (app_info/"dir").exist?
    app_info.glob("*.info{,.gz}") do |f|
      quiet_system Formula["texinfo"].bin/"install-info", "--quiet", "--info-dir=#{app_info}", f
    end
  end

  # Sign the executable as org.gnu.Emacs so the Local Network privacy setting
  # applies (see Library/emacs-app-sign).  Post-install runs after Homebrew's
  # own linkage fixes and re-signing, so this identifier is the one that ships.
  post_install_steps do
    run "emacs-app-sign", base: :libexec, args: ["{{prefix}}/Emacs.app"]
  end

  def caveats
    <<~EOS
      This is jdtsmith take on YAMAMOTO Mitsuharu's "Mac port" addition
      to GNU Emacs 31. This provides a native GUI support for Mac OS X
      10.10 - 15. After installing, see README-mac and NEWS-mac
      in #{prefix} for the port details.

      Emacs.app was installed to:
        #{prefix}

      Its executable is ad-hoc signed with the bundle identifier (org.gnu.Emacs)
      so that the Local Network privacy setting applies to Emacs and its
      subprocesses.  Copy the whole app (cp -a / ditto) to keep that signature,
      or re-apply it to a copy with:
        #{opt_libexec}/emacs-app-sign /Applications/Emacs.app

      To link the application to default App location and CLI scripts, please checkout:
        https://github.com/pkryger/homebrew-emacsmacport-exp/blob/master/docs/emacs-start-helpers.md

      If you are using Doom Emacs, be sure to run doom sync:
        ~/.emacs.d/bin/doom sync

      For an Emacs.app CLI starter, see:
        https://gist.github.com/4043945

      Emacs mac port also available on MacPorts with name "emacs-mac-app" and "emacs-mac-app-devel", but they are not maintained by the maintainer of this formula.
    EOS
  end

  test do
    assert_equal "4", shell_output("#{bin}/emacs --batch --eval=\"(print (+ 2 2))\"").strip
  end
end
