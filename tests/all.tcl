# SPDX-License-Identifier: MPL-2.0
# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.

package require tcltest 2.2
namespace import ::tcltest::*
configure {*}$argv -singleproc true -testdir [file dirname [info script]] \
    -tmpdir [file join [ns_config ns/parameters logdir] tmp]

set failed [runAllTests]
if {$failed} {
    ns_shutdown -restart
} else {
    ns_shutdown
}
vwait forever
