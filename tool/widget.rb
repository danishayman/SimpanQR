require 'xcodeproj'
Dir.chdir('ios')
project = Xcodeproj::Project.open('Runner.xcodeproj')
runner = project.targets.find { |target| target.name == 'Runner' }
unless project.targets.any? { |target| target.name == 'Deck' }
  deck = project.new_target(:app_extension, 'Deck', :ios, '17.0')
  source = project.main_group.new_group('Deck', 'Deck').new_file('Deck.swift')
  deck.source_build_phase.add_file_reference(source)
  deck.build_configurations.each do |config|
    config.build_settings.merge!(
      'PRODUCT_BUNDLE_IDENTIFIER' => 'my.simpan.simpanqr.Deck',
      'PRODUCT_NAME' => 'Deck',
      'SWIFT_VERSION' => '5.0',
      'SKIP_INSTALL' => 'YES',
      'APPLICATION_EXTENSION_API_ONLY' => 'YES',
      'INFOPLIST_FILE' => 'Deck/Info.plist',
      'CODE_SIGN_ENTITLEMENTS' => 'Wallet.entitlements',
      'TARGETED_DEVICE_FAMILY' => '1,2',
      'LD_RUNPATH_SEARCH_PATHS' => '$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks'
    )
  end
  runner.add_dependency(deck)
  copy = runner.new_copy_files_build_phase('Embed Wallet Extension')
  copy.symbol_dst_subfolder_spec = :plug_ins
  copy.add_file_reference(deck.product_reference).settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
  runner.build_phases.delete(copy)
  runner.build_phases.insert(0,copy)
end
runner.build_configurations.each do |config|
  config.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Wallet.entitlements'
  config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
end
project.save
plist = Xcodeproj::Plist.read_from_path('Runner/Info.plist')
plist['NSFaceIDUsageDescription'] = 'Unlock your local QR wallet.'
plist['NSPhotoLibraryUsageDescription'] = 'Choose an image to scan on this device.'
plist['CFBundleDisplayName'] = 'SimpanQR'
Xcodeproj::Plist.write_to_path(plist,'Runner/Info.plist')
