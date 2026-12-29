Pod::Spec.new do |s|
  s.name             = 'FourVPS'
  s.version          = '0.0.1'
  s.summary          = 'Swift client for the 4VPS API.'
  s.description      = <<-DESC
    Swift 6 async/await client for the 4vps.su API with typed FetchError handling,
    lenient response decoding, optional request/response/error logging, and zero external dependencies.
  DESC

  s.homepage         = 'https://github.com/roman-okdi/four-vps-ios'
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { 'Roman Imanaliev' => 'newmailri@gmail.com' }
  s.source           = { :git => 'https://github.com/roman-okdi/four-vps-ios.git', :tag => s.version.to_s }

  s.ios.deployment_target = '16.0'
  s.osx.deployment_target = '12.0'
  s.swift_versions = ['6.0']

  s.source_files = 'Sources/FourVPS/**/*.swift'
  s.frameworks   = 'Foundation'
end
