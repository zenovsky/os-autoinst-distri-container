# openQA test
#
# Summary: Precondition for the package tests — connects the test repository
# with the build under test and checks that its metadata is readable.
#
# Variables:
#   REPO_URL           (required) baseurl of the test repository
#   PACKAGE          name of the package under test (used in the report name only)
#   REPO_ID     repository id, default test-repo
#   REPO_GPGKEY      URL of the signing key; if unset, gpgcheck is disabled for the test repository
use Mojo::Base 'basetest';
use utf8;
use testapi;
use StepReport;

# Without the repository there is nothing to install, so stop the job here
sub test_flags { return {fatal => 1} }

sub run {
    my $repo_url = get_var('REPO_URL') or die "REPO_URL is not set\n";
    my $repo = get_var('REPO_ID', 'test-repo');
    my $gpg_key = get_var('REPO_GPGKEY');

    # The values end up in shell commands
    #die "Invalid REPO_ID: '$repo'\n" unless $repo =~ /^[\w.-]+$/;
    #die "REPO_URL must be an http(s) URL without spaces and quotes: '$repo_url'\n" unless $repo_url =~ m{^https?://[^\s'"]+$};

    script_run 'dnf install -y createrepo', 60;
    script_run 'mkdir -p /srv/repo-test';
    script_run 'cd /srv/repo-test';
    script_run 'dnf download -y openssh', 60;
    script_run 'createrepo_c .';

    step 'Предусловие. Добавление тестового репозитория' => sub {
        # metadata_expire=0: the repository is rebuilt by the pipeline, stale metadata must never be used
        my @lines = ("[$repo]", "name=$repo", "baseurl=$repo_url", 'enabled=1', 'priority=1', 'metadata_expire=0');
        if ($gpg_key) { push @lines, 'gpgcheck=1', "gpgkey=$gpg_key" }
        else {
            push @lines, 'gpgcheck=0';
            step_log 'REPO_GPGKEY is not set: signature check of the test repository is disabled';
        }
        my $args = join ' ', map { "'$_'" } @lines;
        # Overwrites the file, so a repeated run on the same machine is harmless
        run_cmd "Writing /etc/yum.repos.d/$repo.repo (baseurl $repo_url, priority 1)" =>
          "printf '%s\\n' $args > /etc/yum.repos.d/$repo.repo";
    };

    step 'Предусловие. Обновление метаданных репозитория' => sub {
        run_cmd "Refreshing metadata of the repository $repo" => "dnf -y makecache --refresh --repo $repo", timeout => 300;
    };

    step 'Предусловие. Проверка списка подключённых репозиториев' => sub {
        run_cmd 'Printing the connected repositories' => 'dnf repolist --enabled -v';
        run_cmd "Checking that $repo is enabled" => "dnf -q repolist --enabled | grep -w '$repo'";
    };
}

# One report per package: the suite name keeps the packages apart in Allure/JUnit
sub suite_name { return 'package-pretest-' . get_var('PACKAGE', 'unknown') }

sub post_fail_hook { write_step_report(suite_name(), failed => 1) }

1;
