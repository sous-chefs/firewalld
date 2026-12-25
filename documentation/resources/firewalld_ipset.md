# firewalld_ipset

[Back to resource list](../README.md#resources)

## Provides

- :firewalld_ipset

## Actions

- `:update`

## Properties

| Name                   | Name? | Type                   | Default                          | Description                                      | Allowed Values       |
| ---------------------- | ----- | ---------------------- | -------------------------------- | -------------------------------------------------| -------------------- |
|`version`               ||String                  |                                  |see version attribute of ipset tag in [firewalld.ipset(5)](https://firewalld.org/documentation/man-pages/firewalld.ipset.html).|                      |
|`short`                  |✓|String                  |                                  |see short tag in [firewalld.ipset(5)](https://firewalld.org/documentation/man-pages/firewalld.ipset.html).              |                      |
|`description`           ||String                  |                                  |see description tag in [firewalld.ipset(5)](https://firewalld.org/documentation/man-pages/firewalld.ipset.html).        |                      |
|`type`                  ||String                  |                                  |see type attribute of ipset tag in [firewalld.ipset(5)](https://firewalld.org/documentation/man-pages/firewalld.ipset.html).|  `'hash:ip'` `'hash:ip,mark'` `'hash:ip,port'` `'hash:ip,port,ip'` `'hash:ip,port,net'` `'hash:mac'` `'hash:net'` `'hash:net,iface'` `'hash:net,net'` `'hash:net,port'` `'hash:net,port,net'`   |
|`options`               ||Hash                    |                                  |hash of {option : value} . See options tag in [firewalld.ipset(5)](https://firewalld.org/documentation/man-pages/firewalld.ipset.html).|                      |
|`entries`               ||Array, String           |                                  |array of entries, see entry tag in [firewalld.ipset(5)](https://firewalld.org/documentation/man-pages/firewalld.ipset.html).|                      |

## Examples

See the [recipe used for testing](../../test/cookbooks/test/recipes/firewalld_dbus.rb).

## Removal and convergence

Use `action :delete` to remove the named permanent object and reload firewalld.
An absent object is a no-op. Unspecified optional properties are preserved;
explicit false and empty arrays are applied. The description defaults to the
resource name. Declare `firewalld 'default'` first to install and load D-Bus.

## Managing membership

Use `:update` with `entries` to own the entire membership. Duplicate entries
and differences in order do not cause reloads. Omit `type` to retain an
existing set's type. New sets default to `hash:ip`. Option keys and values
are converted to strings for D-Bus.

Use `:add_entries` or `:remove_entries` to manage only selected members.
Both actions require non-empty `entries` and leave metadata untouched.
Create the set before adding members. Removing from a missing set does
nothing. Changes read and replace the permanent entry list, so coordinate
writers to avoid losing concurrent updates.

```ruby
firewalld_ipset 'monitoring' do
  entries '192.0.2.10'
  action :add_entries
end
```
