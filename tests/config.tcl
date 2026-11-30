# SPDX-License-Identifier: MPL-2.0
# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.

# Run from the module directory (make test does this automatically).
set moduleRoot [file normalize [pwd]]
set bindir [file dirname [ns_info nsd]]
set logdir [file join $moduleRoot tests .test]
file mkdir $logdir [file join $logdir tmp]
set testport 18086
if {[info exists ::env(NSMARKDOWN_TEST_PORT)]} {
    set testport $::env(NSMARKDOWN_TEST_PORT)
}

ns_section ns/parameters {
    ns_param home [file dirname $bindir]
    ns_param logdir $logdir
    ns_param shutdowntimeout 1
}
ns_section ns/servers {ns_param test "Markdown tests"}
ns_section ns/server/test/fastpath {
    ns_param pagedir [file join $moduleRoot examples]
}
ns_section ns/server/test/modules {
    ns_param nsmarkdown [file join $moduleRoot nsmarkdown.so]
    ns_param nssock [file join $bindir nssock.so]
}
ns_section ns/server/test/module/nssock {
    ns_param address 127.0.0.1
    ns_param port $testport
}
ns_section ns/server/test/tcl {
    ns_param library [file join $moduleRoot tests library]
}
