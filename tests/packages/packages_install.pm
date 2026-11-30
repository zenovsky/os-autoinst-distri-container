# openQA test
#
# Summary: Universal installation of the package under test from the test
# repository (the repository itself is connected by a precondition).
# One job tests one package.
#
# Variables:
#   PACKAGE                  (required) name of the package under test
#   REPO_ID             repository id, default test-repo
#   PACKAGE_INSTALL_TIMEOUT  seconds allowed for dnf install, default 600
use Mojo::Base 'basetest';
use utf8;
use testapi;
use StepReport;

# A failed installation makes all following package checks meaningless
sub test_flags { return {fatal => 1} }

sub run {
    my $package = get_var('PACKAGE') or die "PACKAGE is not set\n";
    my $repo = get_var('TEST_REPO_ID', 'test-repo');
    my $timeout = get_var('PACKAGE_INSTALL_TIMEOUT', 600);

    # The values end up in a shell command, so accept plain names only
    #die "Invalid PACKAGE or TEST_REPO_ID\n" unless $package =~ /^[\w.+-]+$/ && $repo =~ /^[\w.-]+$/;

    step 'Установка пакета из тестового репозитория' => sub {
        run_cmd "Installing $package from the repository $repo" =>
          "dnf install -y --enablerepo=$repo $package", timeout => $timeout, quiet => 1;
    };
}

# eval: a dead console must not prevent the step report from being written
sub collect_logs {
    eval { upload_logs($_, failok => 1) for qw(/var/log/dnf.log /var/log/dnf.rpm.log) };
    return;
}

# One report per package: the suite name keeps the packages apart in Allure/JUnit
sub suite_name { return 'package-install-' . get_var('PACKAGE', 'unknown') }

sub post_fail_hook {
    collect_logs();
    write_step_report(suite_name(), failed => 1);
}

sub post_run_hook {
    collect_logs();
    write_step_report(suite_name());
}

1;
