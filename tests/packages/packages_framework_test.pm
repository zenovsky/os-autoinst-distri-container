use Mojo::Base 'basetest';
use utf8;
use testapi;
use StepReport;

sub run {

    script_run 'dnf install -y createrepo', 60;
    script_run 'mkdir -p /srv/repo-test';
    script_run 'cd /srv/repo-test';
    script_run 'dnf download -y openssh', 60;
    script_run 'createrepo_c .';

}

1;
