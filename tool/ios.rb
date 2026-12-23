require 'xcodeproj'
Dir.chdir('ios')
project = Xcodeproj::Project.open('Runner.xcodeproj')
runner = project.targets.find { |target| target.name == 'Runner' }
runner.build_configurations.each do |config|
  config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
end
# Apple's privacy manifest has to be inside the app, not only in the folder.
group = project.main_group['Runner']
unless group.files.any? { |file| file.path == 'PrivacyInfo.xcprivacy' }
  runner.resources_build_phase.add_file_reference(group.new_file('PrivacyInfo.xcprivacy'))
end
project.save
plist = Xcodeproj::Plist.read_from_path('Runner/Info.plist')
plist['NSFaceIDUsageDescription'] = 'Unlock your local QR wallet.'
plist['NSPhotoLibraryUsageDescription'] = 'Choose an image to scan on this device.'
plist['NSPhotoLibraryAddUsageDescription'] = 'Save a QR code to your photos when you ask.'
plist['CFBundleDisplayName'] = 'SimpanQR'
Xcodeproj::Plist.write_to_path(plist,'Runner/Info.plist')
