require 'xcodeproj'

root = File.expand_path(__dir__)
project = Xcodeproj::Project.new(File.join(root, 'YearPace.xcodeproj'))
project.root_object.development_region = 'en'
project.root_object.known_regions = ['en', 'es', 'fr', 'Base']
project.build_configurations.each do |config|
  config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
  config.build_settings['SWIFT_VERSION'] = '5.0'
  config.build_settings['CLANG_ENABLE_MODULES'] = 'YES'
end

app = project.new_target(:application, 'MileVersus', :ios, '17.0')
widget = project.new_target(:app_extension, 'MileVersusWidget', :ios, '17.0')
tests = project.new_target(:unit_test_bundle, 'MileVersusTests', :ios, '17.0')
uitests = project.new_target(:ui_test_bundle, 'MileVersusUITests', :ios, '17.0')
project.files.select { |file| File.extname(file.path.to_s) == '.framework' }.each do |framework|
  framework.path = "System/Library/Frameworks/#{File.basename(framework.path)}"
  framework.source_tree = 'SDKROOT'
end

{
  'App' => [app],
  'Shared' => [app, widget],
  'Widget' => [widget],
  'Tests' => [tests],
  'UITests' => [uitests]
}.each do |directory, targets|
  group = project.main_group.new_group(directory, directory)
  Dir.glob(File.join(root, directory, '*')).sort.each do |path|
    ref = group.new_file(File.basename(path))
    targets.each { |target| target.source_build_phase.add_file_reference(ref) } if File.extname(path) == '.swift'
    targets.each { |target| target.resources_build_phase.add_file_reference(ref) } if ['.xcprivacy', '.xcstrings'].include?(File.extname(path))
  end
end
shared = project.main_group.groups.find { |group| group.display_name == 'Shared' }
['YearProgress.swift', 'Copy.swift', 'Appearance.swift', 'PaceTypography.swift', 'RunningData.swift', 'SampleData.swift', 'PaceCard.swift'].each do |name|
  tests.source_build_phase.add_file_reference(shared.files.find { |file| file.path == name })
end
tests.resources_build_phase.add_file_reference(shared.files.find { |file| file.path == 'Localizable.xcstrings' })

[app, widget, tests, uitests].each do |target|
  target.build_configurations.each do |config|
    settings = config.build_settings
    settings['SWIFT_VERSION'] = '5.0'
    settings['TARGETED_DEVICE_FAMILY'] = '1'
    settings['CODE_SIGN_STYLE'] = 'Automatic'
    settings['GENERATE_INFOPLIST_FILE'] = 'YES'
    settings['CURRENT_PROJECT_VERSION'] = '1'
    settings['MARKETING_VERSION'] = '1.0'
    bundle_identifier = {
      app => 'com.twomuch.mileversus',
      widget => 'com.twomuch.mileversus.widget',
      tests => 'com.twomuch.mileversus.tests',
      uitests => 'com.twomuch.mileversus.uitests'
    }.fetch(target)
    settings['PRODUCT_BUNDLE_IDENTIFIER'] = bundle_identifier
    settings['SWIFT_EMIT_LOC_STRINGS'] = 'YES'
    settings['ENABLE_USER_SCRIPT_SANDBOXING'] = 'YES'
    settings['SUPPORTED_PLATFORMS'] = 'iphoneos iphonesimulator'
    settings['SUPPORTS_MACCATALYST'] = 'NO'
  end
end

{ app => ['App/Info.plist', 'App/YearPace.entitlements'], widget => ['Widget/Info.plist', 'Widget/YearPaceWidget.entitlements'] }.each do |target, paths|
  target.build_configurations.each do |config|
    config.build_settings['INFOPLIST_FILE'] = paths[0]
    config.build_settings['CODE_SIGN_ENTITLEMENTS'] = paths[1]
  end
  project.root_object.attributes['TargetAttributes'] ||= {}
  capabilities = { 'com.apple.ApplicationGroups.iOS' => { 'enabled' => 1 } }
  capabilities['com.apple.HealthKit'] = { 'enabled' => 1 } if target == app
  project.root_object.attributes['TargetAttributes'][target.uuid] = { 'SystemCapabilities' => capabilities }
end
widget.build_configurations.each do |config|
  config.build_settings['APPLICATION_EXTENSION_API_ONLY'] = 'YES'
  config.build_settings['SKIP_INSTALL'] = 'YES'
end
uitests.add_dependency(app)
uitests.build_configurations.each { |config| config.build_settings['TEST_TARGET_NAME'] = 'MileVersus' }
app.add_dependency(widget)
embed = app.new_copy_files_build_phase('Embed App Extensions')
embed.dst_subfolder_spec = '13'
embed.add_file_reference(widget.product_reference).settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
project.save

scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(app)
scheme.set_launch_target(app)
scheme.add_test_target(tests)
scheme.add_test_target(uitests)
scheme.launch_action.xml_element.attributes['language'] = 'en'
scheme.launch_action.xml_element.attributes['region'] = 'US'
scheme.test_action.xml_element.attributes['language'] = 'en'
scheme.test_action.xml_element.attributes['region'] = 'US'
scheme.save_as(project.path, 'MileVersus', true)
