# Changelog

## [0.3.14](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.3.13...v0.3.14) (2026-12-23)


### Bug Fixes

* health_check flake and stdio transport for Mix releases ([#114](https://github.com/joshrotenberg/hexpm-mcp/issues/114)) ([eba96b8](https://github.com/joshrotenberg/hexpm-mcp/commit/eba96b8a36d6f863cd2dd84fa01895a9f5a9f611))
* **release:** use the verified Tinfoil publisher ([a1424ff](https://github.com/joshrotenberg/hexpm-mcp/commit/a1424ffff28f9ac2143a09bc54f0b84c16dc52e1))

## [0.3.13](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.3.12...v0.3.13) (2026-12-16)


### Bug Fixes

* **release:** publish only after verifying all uploaded assets ([d641282](https://github.com/joshrotenberg/hexpm-mcp/commit/d64128226638d660bae3ab37a3d9ea8624ec096b))

## [0.3.12](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.3.11...v0.3.12) (2026-12-16)


### Features

* **release:** replace Burrito with Rust Tinfoil ([d0b8d5f](https://github.com/joshrotenberg/hexpm-mcp/commit/d0b8d5f4050852d55c0dde9b0cc64c1d01e1eb12))

## [0.3.11](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.3.10...v0.3.11) (2026-11-29)


### Bug Fixes

* declare read-only annotations on all tools ([#105](https://github.com/joshrotenberg/hexpm-mcp/issues/105)) ([9ada1a9](https://github.com/joshrotenberg/hexpm-mcp/commit/9ada1a967a0d2d1245de5a06e4b71f67d825964a)), closes [#104](https://github.com/joshrotenberg/hexpm-mcp/issues/104)

## [0.3.10](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.3.9...v0.3.10) (2026-10-31)


### Bug Fixes

* ship priv in the Hex package and the Docker image (closes [#100](https://github.com/joshrotenberg/hexpm-mcp/issues/100)) ([#101](https://github.com/joshrotenberg/hexpm-mcp/issues/101)) ([c9d2e8c](https://github.com/joshrotenberg/hexpm-mcp/commit/c9d2e8c4465947444c1a8749275357df247b0c15))

## [0.3.9](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.3.8...v0.3.9) (2026-10-29)


### Features

* add a Claude Code and Codex plugin with a dependency workflow skill (closes [#91](https://github.com/joshrotenberg/hexpm-mcp/issues/91)) ([#97](https://github.com/joshrotenberg/hexpm-mcp/issues/97)) ([bd7f740](https://github.com/joshrotenberg/hexpm-mcp/commit/bd7f74029a7bc408e4cc52be19f4b90f435e9cdc))
* add an init subcommand that installs the plugin through the claude and codex CLIs (closes [#92](https://github.com/joshrotenberg/hexpm-mcp/issues/92)) ([#99](https://github.com/joshrotenberg/hexpm-mcp/issues/99)) ([6f8de59](https://github.com/joshrotenberg/hexpm-mcp/commit/6f8de593265a0fcc00695f7e2a8365246f90180e))
* send server instructions to MCP clients (closes [#90](https://github.com/joshrotenberg/hexpm-mcp/issues/90)) ([#94](https://github.com/joshrotenberg/hexpm-mcp/issues/94)) ([34805c6](https://github.com/joshrotenberg/hexpm-mcp/commit/34805c6217240b90eb90ee9df0af6a44f3976979))


### Bug Fixes

* **deps:** update mint, cowlib and plug_crypto for security advisories (closes [#95](https://github.com/joshrotenberg/hexpm-mcp/issues/95)) ([#96](https://github.com/joshrotenberg/hexpm-mcp/issues/96)) ([8f5cd52](https://github.com/joshrotenberg/hexpm-mcp/commit/8f5cd521a2725fffcb1063b63c4e81d48377dc7a))
* **deps:** update snodo and snodo_jsv to 0.4.3 (closes [#89](https://github.com/joshrotenberg/hexpm-mcp/issues/89)) ([#93](https://github.com/joshrotenberg/hexpm-mcp/issues/93)) ([a8804d6](https://github.com/joshrotenberg/hexpm-mcp/commit/a8804d6f32702664cab3e3a936eb0d808d209dd1))
* **deps:** update snodo to 0.3.0 ([#87](https://github.com/joshrotenberg/hexpm-mcp/issues/87)) ([64fcfbd](https://github.com/joshrotenberg/hexpm-mcp/commit/64fcfbd608af00ddb45c4ba60e2647bb7ada8c9e))
* pin release builds to an OTP that Burrito publishes ([#85](https://github.com/joshrotenberg/hexpm-mcp/issues/85)) ([fc9a3ce](https://github.com/joshrotenberg/hexpm-mcp/commit/fc9a3cea0c2bdf5765c4d41003882ed71bdd52ea))

## [0.3.8](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.3.7...v0.3.8) (2026-09-27)


### Features

* port the MCP layer from anubis_mcp to snodo ([#81](https://github.com/joshrotenberg/hexpm-mcp/issues/81)) ([b8ea5f9](https://github.com/joshrotenberg/hexpm-mcp/commit/b8ea5f9ebfa3212a7fa1560d9179f9c9ffa8c3c7))
* serve 2025-11-25 and 2025-06-18 MCP clients ([#84](https://github.com/joshrotenberg/hexpm-mcp/issues/84)) ([1333f17](https://github.com/joshrotenberg/hexpm-mcp/commit/1333f1770451dc1b614ef4611d198c3d86854cd0))

## [0.3.7](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.3.6...v0.3.7) (2026-07-26)


### Features

* surface the http endpoint path ([#76](https://github.com/joshrotenberg/hexpm-mcp/issues/76)) ([1e349cb](https://github.com/joshrotenberg/hexpm-mcp/commit/1e349cb743976a3069ccedf8cf66779d4f14e21c))


### Bug Fixes

* repair the installer's default install dir and document Gatekeeper ([#74](https://github.com/joshrotenberg/hexpm-mcp/issues/74)) ([3fadbe7](https://github.com/joshrotenberg/hexpm-mcp/commit/3fadbe7fbe50463cbc39f23d358643a39f496c3d))

## [0.3.6](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.3.5...v0.3.6) (2026-07-25)


### Bug Fixes

* bump tinfoil to 0.2.22 so the release tag reaches tinfoil.build ([#71](https://github.com/joshrotenberg/hexpm-mcp/issues/71)) ([cc4c8b1](https://github.com/joshrotenberg/hexpm-mcp/commit/cc4c8b114e5b3e73d024df5ad7009a51e383ae9c))

## [0.3.5](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.3.4...v0.3.5) (2026-07-24)


### Features

* package as a standalone binary with burrito and tinfoil ([#68](https://github.com/joshrotenberg/hexpm-mcp/issues/68)) ([683267e](https://github.com/joshrotenberg/hexpm-mcp/commit/683267eeda53f025f09f916382d9691a79035c63))


### Bug Fixes

* grant the attestation permissions release.yml needs ([#69](https://github.com/joshrotenberg/hexpm-mcp/issues/69)) ([c752a73](https://github.com/joshrotenberg/hexpm-mcp/commit/c752a73e9412f7569c40c213dcb9efa566bee28c))

## [0.3.4](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.3.3...v0.3.4) (2026-07-07)


### Miscellaneous Chores

* sync server.json to 0.3.4 and cut release ([#64](https://github.com/joshrotenberg/hexpm-mcp/issues/64)) ([e966f7b](https://github.com/joshrotenberg/hexpm-mcp/commit/e966f7b650bf36382cdb3d656a91c4f299f3a1c7))

## [0.3.3](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.3.2...v0.3.3) (2026-07-07)


### Features

* add Elixir Toolbox discovery tools and resources ([#59](https://github.com/joshrotenberg/hexpm-mcp/issues/59)) ([97149ee](https://github.com/joshrotenberg/hexpm-mcp/commit/97149eeffea76927a2f31bd63e1939da88c038a2)), closes [#58](https://github.com/joshrotenberg/hexpm-mcp/issues/58)

## [0.3.2](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.3.1...v0.3.2) (2026-06-22)


### Documentation

* add hex badges and library install instructions ([#56](https://github.com/joshrotenberg/hexpm-mcp/issues/56)) ([3f84fcc](https://github.com/joshrotenberg/hexpm-mcp/commit/3f84fcc28b857d63ccf8dc22c60616be9be34f3d))

## [0.3.1](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.3.0...v0.3.1) (2026-06-15)


### Features

* expose the three hexdocs browsing tools ([#46](https://github.com/joshrotenberg/hexpm-mcp/issues/46)) ([0026ac9](https://github.com/joshrotenberg/hexpm-mcp/commit/0026ac93c82f11dafc6ab8ad83de7baa70326232))
* hex.pm packaging — metadata, LICENSE, and ex_doc ([#49](https://github.com/joshrotenberg/hexpm-mcp/issues/49)) ([4870de3](https://github.com/joshrotenberg/hexpm-mcp/commit/4870de3731a1dc6e70302c02b03d9759573543f2))


### Bug Fixes

* avoid atom exhaustion in mix deps parsing ([#51](https://github.com/joshrotenberg/hexpm-mcp/issues/51)) ([7706b20](https://github.com/joshrotenberg/hexpm-mcp/commit/7706b207b8a5a9d57dac04b2ab2096c6e46045e3))
* derive server version from mix and de-flake health test ([#45](https://github.com/joshrotenberg/hexpm-mcp/issues/45)) ([c0061a3](https://github.com/joshrotenberg/hexpm-mcp/commit/c0061a37a00ca8b48775f09d8f3abe773ce38980))

## [0.3.0](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.2.1...v0.3.0) (2026-04-06)


### ⚠ BREAKING CHANGES

* remove reverse_dependencies tool (endpoint doesn't exist) ([#40](https://github.com/joshrotenberg/hexpm-mcp/issues/40))

### Features

* add audit_mix_deps and upgrade_check tools ([#34](https://github.com/joshrotenberg/hexpm-mcp/issues/34)) ([984ea89](https://github.com/joshrotenberg/hexpm-mcp/commit/984ea89cf50d24cf5b461947dd79761f356dc77c))
* add testing feature and MCP integration tests closes [#12](https://github.com/joshrotenberg/hexpm-mcp/issues/12) ([b7688d1](https://github.com/joshrotenberg/hexpm-mcp/commit/b7688d1ed220ff2bd984ce88e211e7a02e3c0415))
* download stats, owners, and comparison tools ([291307e](https://github.com/joshrotenberg/hexpm-mcp/commit/291307ec972d138cf3f6b656ecb9f39ccc943c32))
* health check, audit, and find alternatives ([0dee1ec](https://github.com/joshrotenberg/hexpm-mcp/commit/0dee1ecab643492c006cc2a1d65276859543d4af))
* project foundation — deps, types, client, MCP server ([3272c1e](https://github.com/joshrotenberg/hexpm-mcp/commit/3272c1ea1a4385b805a0576bacf7936ddf33a346))
* project skeleton — tower-mcp, HTTP client, hex.pm API types ([36edaad](https://github.com/joshrotenberg/hexpm-mcp/commit/36edaadd0dc213a1b6ed3654432ca8884b45a26f))
* project skeleton with tower-mcp, HTTP client, and hex.pm types closes [#1](https://github.com/joshrotenberg/hexpm-mcp/issues/1) ([1c08627](https://github.com/joshrotenberg/hexpm-mcp/commit/1c086270e0be1306f0f1750cd11bf119c894c512))
* release details, dependencies, and reverse dependencies ([d7ee102](https://github.com/joshrotenberg/hexpm-mcp/commit/d7ee102436d87774953af5d0bc8662419f36c191))
* rewrite hexpm-mcp in Elixir with Anubis MCP ([53fc1f3](https://github.com/joshrotenberg/hexpm-mcp/commit/53fc1f319bedbbd7b5687e5782f36c60dcd2036d))
* search and package info tools ([756e3f5](https://github.com/joshrotenberg/hexpm-mcp/commit/756e3f5b6f81822f06f2397dd17f4f9dbfb17a4f))
* **tools:** add get_downloads, get_owners, and compare_packages tools ([68b6f9b](https://github.com/joshrotenberg/hexpm-mcp/commit/68b6f9bf69a891a27fb96f4b5f0cd1dc8ea427f8)), closes [#4](https://github.com/joshrotenberg/hexpm-mcp/issues/4)
* **tools:** add get_release, get_dependencies, and get_reverse_dependencies tools closes [#3](https://github.com/joshrotenberg/hexpm-mcp/issues/3) ([6c586a6](https://github.com/joshrotenberg/hexpm-mcp/commit/6c586a659f75778ab3199a541e9416d8d67dfb4b))
* **tools:** add package_health_check, audit_dependencies, and find_alternatives tools ([39c1761](https://github.com/joshrotenberg/hexpm-mcp/commit/39c1761072f8f317b5326f1dee10f2e39bb11bbe)), closes [#5](https://github.com/joshrotenberg/hexpm-mcp/issues/5)
* **tools:** add search_packages, get_package_info, and get_package_versions tools ([c108ee0](https://github.com/joshrotenberg/hexpm-mcp/commit/c108ee0dc0085e26102be589d199a907680589d8)), closes [#2](https://github.com/joshrotenberg/hexpm-mcp/issues/2)


### Bug Fixes

* chain deploy from release-please, add hex.pm badge ([#37](https://github.com/joshrotenberg/hexpm-mcp/issues/37)) ([5d82574](https://github.com/joshrotenberg/hexpm-mcp/commit/5d8257482d8a3023eee68e3f57428d31bcda2c72))
* improve HTML-to-markdown conversion for hexdocs pages ([#33](https://github.com/joshrotenberg/hexpm-mcp/issues/33)) ([77efef4](https://github.com/joshrotenberg/hexpm-mcp/commit/77efef4ced5a3539fb52602e58d6f65de56deb56)), closes [#24](https://github.com/joshrotenberg/hexpm-mcp/issues/24)
* increase deploy verification timeouts for Fly cold starts ([#42](https://github.com/joshrotenberg/hexpm-mcp/issues/42)) ([9ca0b6e](https://github.com/joshrotenberg/hexpm-mcp/commit/9ca0b6e521df6f95aafa2d3a17e8bab92decc5b1))
* remove reverse_dependencies tool (endpoint doesn't exist) ([#40](https://github.com/joshrotenberg/hexpm-mcp/issues/40)) ([9bf121a](https://github.com/joshrotenberg/hexpm-mcp/commit/9bf121ade5865e5e2f76589a422b881faaae1fef)), closes [#39](https://github.com/joshrotenberg/hexpm-mcp/issues/39)
* use available Docker base image (ubuntu jammy, OTP 28.4.1) ([63c6f82](https://github.com/joshrotenberg/hexpm-mcp/commit/63c6f82ea203f75eb9357968b1c6a2bb5546e55d))

## [0.2.1](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.2.0...v0.2.1) (2026-04-06)


### Bug Fixes

* increase deploy verification timeouts for Fly cold starts ([#42](https://github.com/joshrotenberg/hexpm-mcp/issues/42)) ([9ca0b6e](https://github.com/joshrotenberg/hexpm-mcp/commit/9ca0b6e521df6f95aafa2d3a17e8bab92decc5b1))

## [0.2.0](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.1.2...v0.2.0) (2026-04-06)


### ⚠ BREAKING CHANGES

* remove reverse_dependencies tool (endpoint doesn't exist) ([#40](https://github.com/joshrotenberg/hexpm-mcp/issues/40))

### Bug Fixes

* remove reverse_dependencies tool (endpoint doesn't exist) ([#40](https://github.com/joshrotenberg/hexpm-mcp/issues/40)) ([9bf121a](https://github.com/joshrotenberg/hexpm-mcp/commit/9bf121ade5865e5e2f76589a422b881faaae1fef)), closes [#39](https://github.com/joshrotenberg/hexpm-mcp/issues/39)

## [0.1.2](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.1.1...v0.1.2) (2026-04-06)


### Bug Fixes

* chain deploy from release-please, add hex.pm badge ([#37](https://github.com/joshrotenberg/hexpm-mcp/issues/37)) ([5d82574](https://github.com/joshrotenberg/hexpm-mcp/commit/5d8257482d8a3023eee68e3f57428d31bcda2c72))

## [0.1.1](https://github.com/joshrotenberg/hexpm-mcp/compare/v0.1.0...v0.1.1) (2026-04-06)


### Features

* add audit_mix_deps and upgrade_check tools ([#34](https://github.com/joshrotenberg/hexpm-mcp/issues/34)) ([984ea89](https://github.com/joshrotenberg/hexpm-mcp/commit/984ea89cf50d24cf5b461947dd79761f356dc77c))
* add testing feature and MCP integration tests closes [#12](https://github.com/joshrotenberg/hexpm-mcp/issues/12) ([b7688d1](https://github.com/joshrotenberg/hexpm-mcp/commit/b7688d1ed220ff2bd984ce88e211e7a02e3c0415))
* download stats, owners, and comparison tools ([291307e](https://github.com/joshrotenberg/hexpm-mcp/commit/291307ec972d138cf3f6b656ecb9f39ccc943c32))
* health check, audit, and find alternatives ([0dee1ec](https://github.com/joshrotenberg/hexpm-mcp/commit/0dee1ecab643492c006cc2a1d65276859543d4af))
* project foundation — deps, types, client, MCP server ([3272c1e](https://github.com/joshrotenberg/hexpm-mcp/commit/3272c1ea1a4385b805a0576bacf7936ddf33a346))
* project skeleton — tower-mcp, HTTP client, hex.pm API types ([36edaad](https://github.com/joshrotenberg/hexpm-mcp/commit/36edaadd0dc213a1b6ed3654432ca8884b45a26f))
* project skeleton with tower-mcp, HTTP client, and hex.pm types closes [#1](https://github.com/joshrotenberg/hexpm-mcp/issues/1) ([1c08627](https://github.com/joshrotenberg/hexpm-mcp/commit/1c086270e0be1306f0f1750cd11bf119c894c512))
* release details, dependencies, and reverse dependencies ([d7ee102](https://github.com/joshrotenberg/hexpm-mcp/commit/d7ee102436d87774953af5d0bc8662419f36c191))
* rewrite hexpm-mcp in Elixir with Anubis MCP ([53fc1f3](https://github.com/joshrotenberg/hexpm-mcp/commit/53fc1f319bedbbd7b5687e5782f36c60dcd2036d))
* search and package info tools ([756e3f5](https://github.com/joshrotenberg/hexpm-mcp/commit/756e3f5b6f81822f06f2397dd17f4f9dbfb17a4f))
* **tools:** add get_downloads, get_owners, and compare_packages tools ([68b6f9b](https://github.com/joshrotenberg/hexpm-mcp/commit/68b6f9bf69a891a27fb96f4b5f0cd1dc8ea427f8)), closes [#4](https://github.com/joshrotenberg/hexpm-mcp/issues/4)
* **tools:** add get_release, get_dependencies, and get_reverse_dependencies tools closes [#3](https://github.com/joshrotenberg/hexpm-mcp/issues/3) ([6c586a6](https://github.com/joshrotenberg/hexpm-mcp/commit/6c586a659f75778ab3199a541e9416d8d67dfb4b))
* **tools:** add package_health_check, audit_dependencies, and find_alternatives tools ([39c1761](https://github.com/joshrotenberg/hexpm-mcp/commit/39c1761072f8f317b5326f1dee10f2e39bb11bbe)), closes [#5](https://github.com/joshrotenberg/hexpm-mcp/issues/5)
* **tools:** add search_packages, get_package_info, and get_package_versions tools ([c108ee0](https://github.com/joshrotenberg/hexpm-mcp/commit/c108ee0dc0085e26102be589d199a907680589d8)), closes [#2](https://github.com/joshrotenberg/hexpm-mcp/issues/2)


### Bug Fixes

* improve HTML-to-markdown conversion for hexdocs pages ([#33](https://github.com/joshrotenberg/hexpm-mcp/issues/33)) ([77efef4](https://github.com/joshrotenberg/hexpm-mcp/commit/77efef4ced5a3539fb52602e58d6f65de56deb56)), closes [#24](https://github.com/joshrotenberg/hexpm-mcp/issues/24)
* use available Docker base image (ubuntu jammy, OTP 28.4.1) ([63c6f82](https://github.com/joshrotenberg/hexpm-mcp/commit/63c6f82ea203f75eb9357968b1c6a2bb5546e55d))
