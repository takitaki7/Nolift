// EASがサーバーでする署名とバージョンの書きこみを、にせの値で試す（CI用。鍵は使わない）
import { IOSConfig } from '@expo/config-plugins';
import plist from '@expo/plist';
import fs from 'fs';
import path from 'path';
const root = process.cwd(), targetName = 'Nolift', buildConfiguration = 'Release';
IOSConfig.ProvisioningProfile.setProvisioningProfileForPbxproj(root, { targetName, profileName: 'dry-run', appleTeamId: 'ABCDE12345', buildConfiguration });
const settings = IOSConfig.Target.getXCBuildConfigurationFromPbxproj(IOSConfig.XcodeUtils.getPbxproj(root), { targetName, buildConfiguration }).buildSettings;
const file = path.join(root, 'ios', settings.INFOPLIST_FILE.replace(/"/g, '')), info = plist.default.parse(fs.readFileSync(file, 'utf8'));
Object.assign(info, { CFBundleVersion: '7', CFBundleShortVersionString: '1.0.0' });
fs.writeFileSync(file, plist.default.build(info));
const entitlements = IOSConfig.Entitlements.getEntitlementsPath(root, { targetName, buildConfiguration });
if (!entitlements || !fs.readFileSync(entitlements, 'utf8').includes('com.apple.developer.game-center')) throw new Error('entitlementsが見つからない');
if (await IOSConfig.BuildScheme.getApplicationTargetNameForSchemeAsync(root, 'Nolift') !== 'Nolift') throw new Error('schemeが違う');
console.log(settings);
