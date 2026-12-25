# firewalld_zone

[Back to resource list](../README.md#resources)

## Provides

- :firewalld_zone

## Actions

- `:update`

## Properties

| Name                 | Type              | Default | Description                                                                                                                                                  |
| -----------          | -------------     | ------- | ------------------------------------                                                                                                                         |
| `description`           | `String` |         | see description tag in [firewalld.zone(5)](https://firewalld.org/documentation/man-pages/firewalld.zone.html).                                               |
| `forward`               | `[true, false]`   |         | see forward tag in [firewalld.zone(5)](https://firewalld.org/documentation/man-pages/firewalld.zone.html).                                                   |
| `forward_ports`         | `[Array, String, Hash]` |         | array of (port, protocol, to-port, to-addr). See forward-port tag in [firewalld.zone(5)](https://firewalld.org/documentation/man-pages/firewalld.zone.html). |
| `icmp_block_inversion`  | `[true, false]`   |         | see icmp-block-inversion tag in [firewalld.zone(5)](https://firewalld.org/documentation/man-pages/firewalld.zone.html).                                      |
| `icmp_blocks`           | `[Array, String]` |         | array of icmp-blocks. See icmp-block tag in [firewalld.zone(5)](https://firewalld.org/documentation/man-pages/firewalld.zone.html).                          |
| `interfaces`            | `[Array, String]` |         | array of interfaces. See interface tag in [firewalld.zone(5)](https://firewalld.org/documentation/man-pages/firewalld.zone.html).                            |
| `masquerade`            | `[true, false]`   |         | see masquerade tag in [firewalld.zone(5)](https://firewalld.org/documentation/man-pages/firewalld.zone.html).                                                |
| `ports`                 | `[Array, String]` |         | array of port and protocol pairs. See port tag in [firewalld.zone(5)](https://firewalld.org/documentation/man-pages/firewalld.zone.html).                    |
| `protocols`             | `[Array, String]` |         | array of protocols, see protocol tag in [firewalld.zone(5)](https://firewalld.org/documentation/man-pages/firewalld.zone.html).                              |
| `rules_str`             | `[Array, String]` |         | array of rich-language rules. See rule tag in [firewalld.zone(5)](https://firewalld.org/documentation/man-pages/firewalld.zone.html).                        |
| `services`              | `[Array, String]` |         | array of service names, see service tag in [firewalld.zone(5)](https://firewalld.org/documentation/man-pages/firewalld.zone.html).                           |
| `short`                 | `String`          |         | see short tag in [firewalld.zone(5)](https://firewalld.org/documentation/man-pages/firewalld.zone.html).                                                     |
| `source_ports`          | `[Array, String]` |         | array of port and protocol pairs. See source-port tag in [firewalld.zone(5)](https://firewalld.org/documentation/man-pages/firewalld.zone.html).             |
| `sources`               | `[Array, String]` |         | array of source addresses. See source tag in [firewalld.zone(5)](https://firewalld.org/documentation/man-pages/firewalld.zone.html).                         |
| `target`                | `String`          |         | see target attribute of zone tag in [firewalld.zone(5)](https://firewalld.org/documentation/man-pages/firewalld.zone.html).                                  |
| `version`               | `String`          |         | see version attribute of zone tag in [firewalld.zone(5)](https://firewalld.org/documentation/man-pages/firewalld.zone.html).                                 |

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
firewalld_zone 'managed' do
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
