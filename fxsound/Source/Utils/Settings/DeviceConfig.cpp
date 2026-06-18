/*
FxSound
Copyright (C) 2026  FxSound LLC

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU Affero General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU Affero General Public License for more details.

You should have received a copy of the GNU Affero General Public License
along with this program.  If not, see <http://www.gnu.org/licenses/>.
*/

#include "DeviceConfig.h"
#include "Settings.h"

namespace FxSound
{
    static bool matchesDeviceId(const DeviceConfig& device_config, const SoundDevice& sound_device)
    {
        return device_config.device_id.isNotEmpty() && device_config.device_id == sound_device.pwszID.c_str();
    }

    static bool matchesDeviceName(const DeviceConfig& device_config, const SoundDevice& sound_device)
    {
        return device_config.device_name == sound_device.deviceFriendlyName.c_str();
    }

    static bool hasUniqueDeviceName(const std::vector<SoundDevice>& sound_devices, const SoundDevice& sound_device)
    {
        int matching_names = 0;
        for (const auto& other_device : sound_devices)
        {
            if (other_device.isRealDevice && other_device.deviceFriendlyName == sound_device.deviceFriendlyName)
            {
                matching_names++;
            }
        }

        return matching_names == 1;
    }

    void DeviceConfig::initDeviceConfigs(Settings& settings, std::vector<SoundDevice>& sound_devices)
    {
        juce::Array<DeviceConfig> device_configs;

        std::sort(sound_devices.begin(), sound_devices.end(),
            [](const SoundDevice& a, const SoundDevice& b)
            {
                return a.isActive > b.isActive;
            });

        std::sort(sound_devices.begin(), sound_devices.end(),
            [](const SoundDevice& a, const SoundDevice& b)
            {
                return (a.isDefaultDevice || a.isTargetedRealPlaybackDevice) > (b.isDefaultDevice || b.isTargetedRealPlaybackDevice);
            });

        for (auto sound_device : sound_devices)
        {
            if (sound_device.isRealDevice)
            {
                DeviceConfig device_config = { sound_device.pwszID.c_str() , sound_device.deviceFriendlyName.c_str(), "" };
                device_configs.add(device_config);
            }            
        }

        saveDeviceConfigs(settings, "device_configs", device_configs);
    }

    void DeviceConfig::updateDeviceConfigs(Settings& settings, const std::vector<SoundDevice>& sound_devices)
    {
        juce::Array<DeviceConfig> device_configs = loadDeviceConfigs(settings, "device_configs");

        bool save_config = false;
        for (auto sound_device : sound_devices)
        {
            if (!sound_device.isRealDevice)
                continue;

            bool device_found = false;
            for (auto i = 0; i < device_configs.size(); i++)
            {
                auto& device_config = device_configs.getReference(i);
                if (matchesDeviceId(device_config, sound_device))
                {
                    device_found = true;
                    if (device_config.device_id != sound_device.pwszID.c_str() ||
                        device_config.device_name != sound_device.deviceFriendlyName.c_str())
                    {
                        device_config.device_id = sound_device.pwszID.c_str();
                        device_config.device_name = sound_device.deviceFriendlyName.c_str();
                        save_config = true;
                    }
                    break;
                }
            }

            if (!device_found && hasUniqueDeviceName(sound_devices, sound_device))
            {
                for (auto i = 0; i < device_configs.size(); i++)
                {
                    auto& device_config = device_configs.getReference(i);
                    if (matchesDeviceName(device_config, sound_device))
                    {
                        device_found = true;
                        if (device_config.device_id != sound_device.pwszID.c_str())
                        {
                            device_config.device_id = sound_device.pwszID.c_str();
                            save_config = true;
                        }
                        break;
                    }
                }
            }
            if (!device_found)
            {
                save_config = true;
                DeviceConfig device_config = { sound_device.pwszID.c_str() , sound_device.deviceFriendlyName.c_str(), "" };
                device_configs.add(device_config);
            }
        }

        if (save_config)
        {
            saveDeviceConfigs(settings, "device_configs", device_configs);
        }
    }

    DeviceConfig DeviceConfig::getDeviceConfig(Settings& settings, juce::String device_id, juce::String device_name)
    {
        juce::Array<DeviceConfig> device_configs = loadDeviceConfigs(settings, "device_configs");

        for (auto device_config : device_configs)
        {
            if (device_id.isNotEmpty() && device_config.device_id == device_id)
            {
                return device_config;
            }
        }

        DeviceConfig legacy_device_config;
        auto legacy_device_config_count = 0;
        for (auto device_config : device_configs)
        {
            if (device_config.device_id.isEmpty() && device_config.device_name == device_name)
            {
                legacy_device_config = device_config;
                legacy_device_config_count++;
            }
        }

        if (legacy_device_config_count == 1)
        {
            return legacy_device_config;
        }

        return {};
    }

    DeviceConfig DeviceConfig::getDeviceConfig(Settings& settings, juce::String device_name)
    {
        juce::Array<DeviceConfig> device_configs = loadDeviceConfigs(settings, "device_configs");

        for (auto device_config : device_configs)
        {
            if (device_config.device_name == device_name)
            {
                return device_config;
            }
        }

        return {};
    }

    juce::var DeviceConfig::toJson(const DeviceConfig& device_config)
    {
        auto* obj = new juce::DynamicObject();
        obj->setProperty("device_id", device_config.device_id);
        obj->setProperty("device_name", device_config.device_name);
        obj->setProperty("preset", device_config.preset);

        return juce::var(obj);
    }

    DeviceConfig DeviceConfig::fromJson(const juce::var& v)
    {
        DeviceConfig device_config;

        if (auto* obj = v.getDynamicObject())
        {
            device_config.device_id = obj->getProperty("device_id").toString();
            device_config.device_name = obj->getProperty("device_name").toString();
            device_config.preset = obj->getProperty("preset").toString();
        }

        return device_config;
    }

    juce::Array<DeviceConfig> DeviceConfig::removeDuplicates(const juce::Array<DeviceConfig>& device_configs)
    {
        juce::Array<DeviceConfig> result;
        juce::StringArray duplicate_keys;

        for (const auto& device_config : device_configs)
        {
            auto duplicate_key = device_config.device_id.isNotEmpty() ? device_config.device_id : device_config.device_name;
            if (!duplicate_keys.contains(duplicate_key))
            {
                duplicate_keys.add(duplicate_key);
                result.add(device_config);
            }
        }

        return result;
    }

    juce::Array<DeviceConfig> DeviceConfig::loadDeviceConfigs(Settings& settings, juce::StringRef key)
    {
        juce::Array<DeviceConfig> device_configs;

        auto json = settings.getJson(key);
        if (!json.isArray())
            return device_configs;

        const auto& jsonArray = *json.getArray();

        for (const auto& device_config : jsonArray)
        {
            device_configs.add(fromJson(device_config));
        }

        return removeDuplicates(device_configs);
    }

    void DeviceConfig::saveDeviceConfigs(Settings& settings, juce::StringRef key, const juce::Array<DeviceConfig>& device_configs)
    {
        juce::Array<juce::var> jsonArray;
        jsonArray.ensureStorageAllocated(device_configs.size());

        for (const auto& device_config : device_configs)
        {
            jsonArray.add(toJson(device_config));
        }

        settings.setJson(key, juce::var(jsonArray));
    }
}
