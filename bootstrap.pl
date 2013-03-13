#!/usr/bin/env perl6
use v6;
use lib 'ext/File__Tools/lib/';
use Shell::Command;


sub MAIN() {
    say '==> Bootstrapping Panda';

    my $is_win = $*OS eq 'MSWin32';

    my $panda-base;
    my $destdir = %*ENV<DESTDIR>;
    my $prefix = %*ENV<PREFIX>;

    $destdir = "{cwd}/$destdir" if defined($destdir) && $*OS ne 'MSWin32' && $destdir !~~ /^ '/' /;
    $prefix = get_prefix() if defined($prefix) && $*OS ne 'MSWin32' && $prefix !~~ /^ '/' /;
    
    for grep(*.defined, $destdir, $prefix, %*CUSTOM_LIB<site home>) -> $dest, $pref {
        $destdir = $dest;
        $prefix  = $pref;
        $panda-base = "$destdir$prefix/panda";
        try mkdir "$destdir$prefix";
        try mkpath $panda-base unless $panda-base.IO ~~ :d;
        last if $panda-base.path.w
    }
    unless $panda-base.path.w {
        warn "panda-base: { $panda-base.perl }";
        die "Found no writable directory into which panda could be installed";
    }

    my $projects  = slurp 'projects.json.bootstrap';
      $projects ~~ s:g/_BASEDIR_/{cwd}\/ext/;
      $projects .= subst('\\', '/', :g) if $is_win;

    given open "$panda-base/projects.json", :w {
        .say: $projects;
        .close;
    }

    my $env_sep = $is_win ?? ';' !! ':';

    %*ENV<PERL6LIB> ~= "{$env_sep}$destdir$prefix/lib";
    %*ENV<PERL6LIB> ~= "{$env_sep}{cwd}/ext/File__Tools/lib";
    %*ENV<PERL6LIB> ~= "{$env_sep}{cwd}/ext/JSON__Tiny/lib";
    %*ENV<PERL6LIB> ~= "{$env_sep}{cwd}/ext/Test__Mock/lib";
    %*ENV<PERL6LIB> ~= "{$env_sep}{cwd}/lib";

    shell "perl6 bin/panda install File::Tools JSON::Tiny Test::Mock {cwd}";
    rm_rf "$destdir$prefix/panda/src"; # XXX This shouldn't be necessary, I think
                                # that src should not be kept at all, but
                                # I figure out how to do that nicely, let's
                                # at least free boostrap from it

    say "==> Please make sure that $destdir$prefix/bin is in your PATH";

    unlink "$panda-base/projects.json";
}


#From UFO source, credits to masak.
sub get_prefix() {
    my @tried;
    for <site home> -> $loc {
        my $path = %*CUSTOM_LIB{$loc};
        push @tried, $path;
        mkpath($path);
        next unless $path.path.d;
        say 'WARNING: You need to re-install panda whenver you ',
            $loc eq 'site' ?? 'update to a new Rakudo version'
                           !! 'recompile Rakudo';

        return $path;
    }
    die "Could not find a writable installation location (tried @tried.join(' and'))";
}