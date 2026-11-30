Name:           dir-watcher
Version:        0.1.0
Release:        1%{?dist}
Summary:        Unix rule-based directory watching utility

License:        MIT
URL:            https://github.com/rxharja/dir-watcher
Source0:        https://github.com/rxharja/dir-watcher/releases/download/0.1.0/dir-watcher-0.1.0.tar.gz

BuildRequires:  make
BuildRequires:  gcc
BuildRequires:  systemd-rpm-macros

%description
A Unix utility for watching a directory and applying rules that match
a filename, extension, or directory name.


%prep
%autosetup


%build
%make_build


%install
%make_install PREFIX=%{_prefix} UNITDIR=%{_userunitdir} PRESETDIR=%{_userpresetdir}


%check
make test


%files
%doc README.md
%license LICENSE.md
%{_bindir}/dir-watcher
%{_userunitdir}/dir-watcher.service
%{_userpresetdir}/90-dir-watcher.preset


%post
%systemd_user_post dir-watcher.service


%preun
%systemd_user_preun dir-watcher.service


%changelog
* Wed Nov 25 2026 Redon Xharja <redon.xharja@solvusglobal.com> - 0.1.0-1
- Initial package
