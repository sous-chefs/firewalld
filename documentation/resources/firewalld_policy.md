# firewalld_policy

[Back to resource list](../README.md#resources)

## Provides

- :firewalld_policy

## Actions

- `:update`

## Properties

| Name            | Name? | Type              | Default    | Description                                                                                                                                                      |                                |
| --------        | ----  | -----             | ---------- | --------                                                                                                                                                         | ------------------------------ |
| `description`   |       | `String`          |            | see description tag in [firewalld.policy(5)](https://firewalld.org/documentation/man-pages/firewalld.policy.html).                                               |                                |
| `egress_zones`  |       | `[Array, String]` |            | array of zone names. See egress-zone tag in [firewalld.policy(5)](https://firewalld.org/documentation/man-pages/firewalld.policy.html).                          |                                |
| `forward_ports` |       | `[Array, String, Hash]` |            | array of [port, protocol, to-port, to-addr]. See forward-port tag in [firewalld.policy(5)](https://firewalld.org/documentation/man-pages/firewalld.policy.html). |                                |
| `icmp_blocks`   |       | `[Array, String]` |            | array of icmp-blocks. See icmp-block tag in [firewalld.policy(5)](https://firewalld.org/documentation/man-pages/firewalld.policy.html).                          |                                |
| `ingress_zones` |       | `[Array, String]` |            | array of zone names. See ingress-zone tag in [firewalld.policy(5)](https://firewalld.org/documentation/man-pages/firewalld.policy.html).                         |                                |
| `masquerade`    |       | `[true, false]`   |            | see masquerade tag in [firewalld.policy(5)](https://firewalld.org/documentation/man-pages/firewalld.policy.html).                                                |                                |
| `ports`         |       | `[Array, String]` |            | array of port and protocol pairs. See port tag in [firewalld.policy(5)](https://firewalld.org/documentation/man-pages/firewalld.policy.html).                    |                                |
| `priority`      |       | `Integer`         |            | see priority tag in [firewalld.policy(5)](https://firewalld.org/documentation/man-pages/firewalld.policy.html).                                                  |                                |
| `protocols`     |       | `[Array, String]` |            | array of protocols, see protocol tag in [firewalld.policy(5)](https://firewalld.org/documentation/man-pages/firewalld.policy.html).                              |                                |
| `rich_rules`    |       | `[Array, String]` |            | array of rich-language rules. See rule tag in [firewalld.policy(5)](https://firewalld.org/documentation/man-pages/firewalld.policy.html).                        |                                |
| `services`      |       | `[Array, String]` |            | array of service names, see service tag in [firewalld.policy(5)](https://firewalld.org/documentation/man-pages/firewalld.policy.html).                           |                                |
| `short`         | ✓     | `String`          |            | see short tag in [firewalld.policy(5)](https://firewalld.org/documentation/man-pages/firewalld.policy.html).                                                     |                                |
| `source_ports`  |       | `[Array, String]` |            | array of port and protocol pairs. See source-port tag in [firewalld.policy(5)](https://firewalld.org/documentation/man-pages/firewalld.policy.html).             |                                |
| `target`        |       | `String`          |            | see target attribute of policy tag in [firewalld.policy(5)](https://firewalld.org/documentation/man-pages/firewalld.policy.html).                                |                                |
| `version`       |       | `String`          |            | see version attribute of policy tag in [firewalld.policy(5)](https://firewalld.org/documentation/man-pages/firewalld.policy.html).                               |                                |

## Examples

See the [recipe used for testing](../../test/cookbooks/test/recipes/firewalld_dbus.rb).

## Removal and convergence

Use `action :delete` to remove the named permanent object and reload firewalld.
An absent object is a no-op. Unspecified optional properties are preserved;
explicit false and empty arrays are applied. The description defaults to the
resource name. Declare `firewalld 'default'` first to install and load D-Bus.

## Port forwarding

Use a single string or hash, or an array mixing both forms. Hash keys may be
strings or symbols. The resource accepts numeric ports and ascending ranges
from 1 through 65535 with `tcp`, `udp`, `sctp` or `dccp`.

```ruby
firewalld_policy 'managed' do
  forward_ports [
    { port: 443, protocol: 'tcp', to_port: 8443 },
    'port=53:proto=udp:toaddr=192.0.2.10',
  ]
end
```

Provide `to_port` for local forwarding or `to_address` for a remote IPv4 or
IPv6 address. A remote destination can also specify `to_port`. Exact duplicates
are removed without changing the order of the remaining forwards. An empty
array clears the list.
