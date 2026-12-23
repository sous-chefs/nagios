# nagios_servicegroup

Declares a Nagios service group object.

## Actions

| Action | Description |
| --- | --- |
| `:create` | Adds or updates the service group (default). |
| `:delete` | Removes the service group. |

## Properties

| Property | Type | Default | Description |
| --- | --- | --- | --- |
| `options` | Hash, Chef::DataBagItem | `{}` | Nagios service group directives. |

## Examples

```ruby
nagios_servicegroup 'web-services' do
  options(
    'alias' => 'Web Services',
    'member_pairs' => [%w(web01 HTTP), %w(web02 HTTP)]
  )
end
```

## Membership

For cookbook-managed services set `servicegroups` on the service, or pass service names through
`members` on the group. Both declarations render once on the service. Nagios resolves the actual
hosts, including any exclusions. This changes the generated servicegroups.cfg file.

Use `member_pairs` for explicit host and service tuples, such as services defined outside this
cookbook. Avoid declaring the same relationship both ways. Duplicate pairs are removed.
Nest groups with `servicegroup_members`. A child does not automatically contain its parent.
