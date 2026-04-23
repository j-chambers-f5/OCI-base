{
    "schemaVersion": "1.0.0",
    "class": "Device",
    "async": true,
    "label": "Onboard BIG-IP into an HA Pair",
    "Common": {
        "class": "Tenant",
        "hostname": "${hostname}",
        "myLicense": {
            "class": "License",
            "licenseType": "regKey",
            "regKey": "${reg_key}"
        },
        "myDns": {
            "class": "DNS",
            "nameServers": [
                "169.254.169.254"
            ],
            "search": [
                "f5.com"
            ]
        },
        "myNtp": {
            "class": "NTP",
            "servers": [
                "169.254.169.254"
            ],
            "timezone": "UTC"
        },
        "admin": {
            "class": "User",
            "userType": "regular",
            "password": "${admin_password}",
            "shell": "bash",
            "keys": ["${ssh_public_key}"]
        },
        "myProvisioning": {
            "class": "Provision",
            "ltm": "nominal"
        },
        "internal": {
            "class": "VLAN",
            "tag": 4093,
            "mtu": 1500,
            "interfaces": [
                {
                    "name": "1.2",
                    "tagged": false
                }
            ]
        },
        "internal-self": {
            "class": "SelfIp",
            "address": "${internal_self_ip}/${internal_mask}",
            "vlan": "internal",
            "allowService": "default",
            "trafficGroup": "traffic-group-local-only"
        },
        "internal-floating-self": {
            "class": "SelfIp",
            "address": "${internal_floating_self_ip}/${internal_mask}",
            "vlan": "internal",
            "allowService": "default",
            "trafficGroup": "traffic-group-1"
        },
        "external": {
            "class": "VLAN",
            "tag": 4094,
            "mtu": 1500,
            "interfaces": [
                {
                    "name": "1.1",
                    "tagged": false
                }
            ]
        },
        "external-localself": {
            "class": "SelfIp",
            "address": "${external_self_ip}/${external_mask}",
            "vlan": "external",
            "allowService": "none",
            "trafficGroup": "traffic-group-local-only"
        },
        "external-self": {
            "class": "SelfIp",
            "address": "${external_floating_self_ip}/${external_mask}",
            "vlan": "external",
            "allowService": "none",
            "trafficGroup": "traffic-group-1"
        },
        "ha": {
            "class": "VLAN",
            "mtu": 1500,
            "interfaces": [
                {
                    "name": "1.3",
                    "tagged": false
                }
            ]
        },
        "ha-self": {
            "class": "SelfIp",
            "address": "${ha_self_ip}/${ha_mask}",
            "vlan": "ha",
            "allowService": "all",
            "trafficGroup": "traffic-group-local-only"
        },
        "default": {
            "class": "Route",
            "gw": "${default_gw}",
            "network": "default",
            "mtu": 1500
        },
        "configsync": {
            "class": "ConfigSync",
            "configsyncIp": "/Common/ha-self/address"
        },
        "failoverAddress": {
            "class": "FailoverUnicast",
            "address": "/Common/ha-self/address"
        },
        "deviceTrust": {
            "class": "DeviceTrust",
            "localUsername": "admin",
            "localPassword": "${admin_password}",
            "remoteHost": "${remote_mgmt_ip}",
            "remoteUsername": "admin",
            "remotePassword": "${admin_password}"
        },
        "failoverGroup": {
            "class": "DeviceGroup",
            "type": "sync-failover",
            "members": ["${bigip_a_hostname}", "${bigip_b_hostname}"],
            "owner": "/Common/failoverGroup/members/0",
            "autoSync": true,
            "saveOnAutoSync": false,
            "networkFailover": true,
            "fullLoadOnSync": false,
            "asmSync": false
        }
    }
}
