# Adds the WidgetKit extension (native/ios/FlowPomodoroWidget, copied to ios/App/FlowPomodoroWidget)
# to the Capacitor Xcode project and embeds it in App.app/PlugIns. Run from the repo root, after `cap sync ios`.
require 'xcodeproj'

project = Xcodeproj::Project.open('ios/App/App.xcodeproj')
app = project.targets.find { |t| t.name == 'App' } or abort('App target not found')
abort('Widget target already present') if project.targets.any? { |t| t.name == 'FlowPomodoroWidget' }

widget = project.new_target(:app_extension, 'FlowPomodoroWidget', :ios, '17.0')
group = project.main_group.new_group('FlowPomodoroWidget', 'FlowPomodoroWidget')
activity = group.new_reference('FlowActivity.swift')
widget.add_file_references([group.new_reference('FlowPomodoroWidget.swift'), activity])
app.source_build_phase.add_file_reference(activity) # the app starts the Live Activity
# Finley drawings (happy / sad, three species), loaded with UIImage(named:)
Dir.glob('ios/App/FlowPomodoroWidget/Finley/*.png').sort.each do |png|
  widget.resources_build_phase.add_file_reference(group.new_reference("Finley/#{File.basename(png)}"))
end
group.new_reference('Info.plist')

app_version = app.build_configurations.first.build_settings['MARKETING_VERSION'] || '1.0'
app_build = app.build_configurations.first.build_settings['CURRENT_PROJECT_VERSION'] || '1'
widget.build_configurations.each do |config|
  s = config.build_settings
  s['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.flowpomodoro.app.FlowPomodoroWidget'
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['INFOPLIST_FILE'] = 'FlowPomodoroWidget/Info.plist'
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['SWIFT_VERSION'] = '5.0'
  s['TARGETED_DEVICE_FAMILY'] = '1,2'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
  s['SKIP_INSTALL'] = 'YES'
  s['MARKETING_VERSION'] = app_version
  s['CURRENT_PROJECT_VERSION'] = app_build
  s['LD_RUNPATH_SEARCH_PATHS'] = ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks']
end

app.add_dependency(widget)
embed = app.new_copy_files_build_phase('Embed Foundation Extensions')
embed.symbol_dst_subfolder_spec = :plug_ins
embed.add_file_reference(widget.product_reference, true).settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }

project.save
puts 'FlowPomodoroWidget extension added'
