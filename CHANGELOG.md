# Changelog

## [v0.1.10] - 2026-12-04

## Changes in v0.1.10

- ✨ **Feature**: docs


*Generated automatically from git commits*

## [v0.1.9] - 2026-12-04

## Changes in v0.1.9

- ✨ **Feature**: Update.


*Generated automatically from git commits*

## [v0.1.8] - 2026-12-04

## Changes in v0.1.8

- ✨ **Feature**: fix ping


*Generated automatically from git commits*

## [v0.1.7] - 2026-11-12

## Changes in v0.1.7

- ✨ **Feature**: Release v0.1.6 - Update forum post and documentation
  - Added HTML forum post for release v0.1.6, detailing new features and download links.
  - Updated scripts to replace 'plua' with 'flua' for building .fqa files.
  - Modified README and project configuration files to reflect changes in build commands and dependencies.
  - Removed obsolete GitHub workflows and added release notes for v0.1.5.


*Generated automatically from git commits*

## [v0.1.6] - 2026-11-12

## Changes in v0.1.6

- ✨ **Feature**: Add code review and bug report documentation for Dirigera project
  - Introduced CODE_REVIEW.md detailing findings and recommendations for the Dirigera QuickApp, highlighting critical issues, security concerns, and suggestions for improvement.
  - Created DIRIGERA_FLUA_BUG_REPORT.md to document bugs encountered during the conversion from plua to flua, including issues with API mode precedence and UI rendering.
  - Added dirigera_plua_flua_migration.md outlining the migration status, what works, and areas needing fixes, along with recommendations for improving the migration process.
- ✨ **Feature**: chore: remove obsolete GitHub workflows and add release v0.1.5 forum post HTML


*Generated automatically from git commits*

## [v0.1.5] - 2026-04-06

## Changes in v0.1.5

- 🐛 **Fix**: enhance error handling in getToken function


*Generated automatically from git commits*

## [v0.1.4] - 2026-04-06

## Changes in v0.1.4

- ✨ **Feature**: add release v0.1.3 forum post HTML
- 🐛 **Fix**: correct formatting of file declarations in Dirigera.lua


*Generated automatically from git commits*

## [v0.1.3] - 2026-04-06

## Changes in v0.1.3

- ✨ **Feature**: chore: update changelog and remove v0.1.1 section; add release v0.1.2 forum post HTML


*Generated automatically from git commits*

## [v0.1.2] - 2026-04-06

## Changes in v0.1.2

- ✨ **Feature**: Refactor code structure for improved readability and maintainability
- ✨ **Feature**: chore: update version to 0.1.1 and enhance changelog for new features
- ✨ **Feature**: chore: initialize versioning and update changelog for v0.1.0
- ✨ **Feature**: add forum post generator and project configuration
  - Introduced `forum-post-generator.sh` to automate the creation of forum posts for releases, including HTML formatting and download links for artifacts.
  - Added `project-config.sh` for project-specific settings, including project name, GitHub repository, and artifact generation configurations.
  - Created `project-config.sh.example` as a template for users to customize their project settings.
  - Implemented `setversion.sh` to update version numbers across multiple files, ensuring consistency in versioning.
  - Enhanced validation and error handling in configuration and version setting scripts.
- ✨ **Feature**: Refactor device classes and update AirSensor functionality
  - Removed duplicate ChildDimmableLight class definition in Devices.lua.
  - Updated LightController to inherit from DirigeraDevice.
  - Enhanced AirSensor class with a change method to handle reachability and update child properties.
  - Fixed waterSensor mapping to use WaterSensor class instead of NoDevice.
  - Updated Dirigera.lua to improve token handling and device initialization.
  - Added new Devices2.lua file with comprehensive device class definitions.
  - Introduced Dirigera2.lua for improved structure and organization of the Dirigera connectivity code.
- ✨ **Feature**: Refactor Dirigera.lua metadata and update version to 1.01
  - Changed metadata format to use new syntax for UID, save, proxy, and other attributes.
  - Updated the debug variable to reflect new settings.
  - Modified the method of retrieving the TOKEN to use environment variables.
  - Adjusted version number from 1.0 to 1.01.
- ✨ **Feature**: Enhance Dirigera and Dirigera2 configurations and add .gitignore and VSCode settings
  - Updated Dirigera.lua to include web UI support and changed token retrieval method.
  - Modified Dirigera2.lua to adjust development path and added web UI support.
  - Introduced .gitignore to exclude unnecessary files from version control.
  - Added VSCode settings for improved development environment configuration.
- ✨ **Feature**: Add link to IKEA Dirigera forum in release information
- ✨ **Feature**: Update development path and modify token management in Dirigera scripts
- ✨ **Feature**: Implement new feature for enhanced user authentication


*Generated automatically from git commits*

- ✨ **Feature**: chore: initialize versioning and update changelog for v0.1.0
- ✨ **Feature**: add forum post generator and project configuration
  - Introduced `forum-post-generator.sh` to automate the creation of forum posts for releases, including HTML formatting and download links for artifacts.
  - Added `project-config.sh` for project-specific settings, including project name, GitHub repository, and artifact generation configurations.
  - Created `project-config.sh.example` as a template for users to customize their project settings.
  - Implemented `setversion.sh` to update version numbers across multiple files, ensuring consistency in versioning.
  - Enhanced validation and error handling in configuration and version setting scripts.
- ✨ **Feature**: Refactor device classes and update AirSensor functionality
  - Removed duplicate ChildDimmableLight class definition in Devices.lua.
  - Updated LightController to inherit from DirigeraDevice.
  - Enhanced AirSensor class with a change method to handle reachability and update child properties.
  - Fixed waterSensor mapping to use WaterSensor class instead of NoDevice.
  - Updated Dirigera.lua to improve token handling and device initialization.
  - Added new Devices2.lua file with comprehensive device class definitions.
  - Introduced Dirigera2.lua for improved structure and organization of the Dirigera connectivity code.
- ✨ **Feature**: Refactor Dirigera.lua metadata and update version to 1.01
  - Changed metadata format to use new syntax for UID, save, proxy, and other attributes.
  - Updated the debug variable to reflect new settings.
  - Modified the method of retrieving the TOKEN to use environment variables.
  - Adjusted version number from 1.0 to 1.01.
- ✨ **Feature**: Enhance Dirigera and Dirigera2 configurations and add .gitignore and VSCode settings
  - Updated Dirigera.lua to include web UI support and changed token retrieval method.
  - Modified Dirigera2.lua to adjust development path and added web UI support.
  - Introduced .gitignore to exclude unnecessary files from version control.
  - Added VSCode settings for improved development environment configuration.
- ✨ **Feature**: Add link to IKEA Dirigera forum in release information
- ✨ **Feature**: Update development path and modify token management in Dirigera scripts
- ✨ **Feature**: Implement new feature for enhanced user authentication


*Generated automatically from git commits*

## [v0.1.0] - 2026-04-06

## Changes in v0.1.0

- ✨ **Feature**: add forum post generator and project configuration
  - Introduced `forum-post-generator.sh` to automate the creation of forum posts for releases, including HTML formatting and download links for artifacts.
  - Added `project-config.sh` for project-specific settings, including project name, GitHub repository, and artifact generation configurations.
  - Created `project-config.sh.example` as a template for users to customize their project settings.
  - Implemented `setversion.sh` to update version numbers across multiple files, ensuring consistency in versioning.
  - Enhanced validation and error handling in configuration and version setting scripts.
- ✨ **Feature**: Refactor device classes and update AirSensor functionality
  - Removed duplicate ChildDimmableLight class definition in Devices.lua.
  - Updated LightController to inherit from DirigeraDevice.
  - Enhanced AirSensor class with a change method to handle reachability and update child properties.
  - Fixed waterSensor mapping to use WaterSensor class instead of NoDevice.
  - Updated Dirigera.lua to improve token handling and device initialization.
  - Added new Devices2.lua file with comprehensive device class definitions.
  - Introduced Dirigera2.lua for improved structure and organization of the Dirigera connectivity code.
- ✨ **Feature**: Refactor Dirigera.lua metadata and update version to 1.01
  - Changed metadata format to use new syntax for UID, save, proxy, and other attributes.
  - Updated the debug variable to reflect new settings.
  - Modified the method of retrieving the TOKEN to use environment variables.
  - Adjusted version number from 1.0 to 1.01.
- ✨ **Feature**: Enhance Dirigera and Dirigera2 configurations and add .gitignore and VSCode settings
  - Updated Dirigera.lua to include web UI support and changed token retrieval method.
  - Modified Dirigera2.lua to adjust development path and added web UI support.
  - Introduced .gitignore to exclude unnecessary files from version control.
  - Added VSCode settings for improved development environment configuration.
- ✨ **Feature**: Add link to IKEA Dirigera forum in release information
- ✨ **Feature**: Update development path and modify token management in Dirigera scripts
- ✨ **Feature**: Implement new feature for enhanced user authentication


*Generated automatically from git commits*

