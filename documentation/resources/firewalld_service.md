# firewalld_service

[Back to resource list](../README.md#resources)

## Provides

- :firewalld_service

## Actions

- `:update`

## Properties

| Name                   | Name? | Type                   | Default                          | Description                                      | Allowed Values       |
| ---------------------- | ----- | ---------------------- | -------------------------------- | -------------------------------------------------| -------------------- |
|`version`               ||String                  |                                  |see version attribute of service tag in [firewalld.service(5)](https://firewalld.org/documentation/man-pages/firewalld.service.html).|                      |
|`short`                  |✓|String                  |                                  |see short tag in [firewalld.service(5)](https://firewalld.org/documentation/man-pages/firewalld.service.html).            |                      |
|`description`           ||String                  |                                  |see description tag in [firewalld.service(5)](https://firewalld.org/documentation/man-pages/firewalld.service.html).      |                      |
|`ports`                 ||Array, String           |                                  |array of port and protocol pairs. See port tag in [firewalld.service(5)](https://firewalld.org/documentation/man-pages/firewalld.service.html).|                      |
|`module_names`          ||Array, String           |                                  |array of kernel netfilter helpers, see module tag in [firewalld.service(5)](https://firewalld.org/documentation/man-pages/firewalld.service.html).|                      |
|`destination`           ||Hash                    |                                  |hash of {IP family : IP address} where 'IP family' key can be either 'ipv4' or 'ipv6'. See destination tag in [firewalld.service(5)](https://firewalld.org/documentation/man-pages/firewalld.service.html).|                      |
|`protocols`             ||Array, String           |                                  |array of protocols, see protocol tag in [firewalld.service(5)](https://firewalld.org/documentation/man-pages/firewalld.service.html).|                      |
|`source_ports`          ||Array, String           |                                  |array of port and protocol pairs. See source-port tag in [firewalld.service(5)](https://firewalld.org/documentation/man-pages/firewalld.service.html).|                      |
|`includes`              ||Array, String           |                                  |array of service includes, see include tag in [firewalld.service(5)](https://firewalld.org/documentation/man-pages/firewalld.service.html).|                      |
|`helpers`               ||Array, String           |                                  |array of service helpers, see helper tag in [firewalld.service(5)](https://firewalld.org/documentation/man-pages/firewalld.service.html).|                      |

## Examples

See the [recipe used for testing](../../test/cookbooks/test/recipes/firewalld_dbus.rb).

## Removal and convergence

Use `action :delete` to remove the named permanent object and reload firewalld.
An absent object is a no-op. Unspecified optional properties are preserved;
explicit false and empty arrays are applied. The description defaults to the
resource name. Declare `firewalld 'default'` first to install and load D-Bus.

## Service settings

Supply ports and source ports as `port/protocol`, for example
`443/tcp` or `10000-10010/udp`. Protocols for port pairs are `tcp`, `udp`,
`sctp` or `dccp`. Destination keys may be symbols or strings for `ipv4`
and `ipv6`. A service cannot include itself.

Chef sends all settings in one request when creating a service. On later
runs it combines changed settings into one update and reloads once. List
order and duplicates are ignored. Use an empty array to clear a list or
`destination({})` to clear both destination families.
