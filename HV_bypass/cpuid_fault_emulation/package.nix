{
  stdenv,
  lib,
  pkgs,
  fetchurl,
  kernelPackages ? pkgs.linuxPackages_latest,
  kernel ? kernelPackages.kernel,
  kernelModuleMakeFlags ? kernelPackages.kernelModuleMakeFlags,
  unzip,
  ...
}:

let
  KERNEL_DIR = "${kernel.dev}/lib/modules/${kernel.modDirVersion}";
in stdenv.mkDerivation (finalAttrs: {
  pname = "cpuid_fault_emulation";
  version = "2026-07-16";

  src = fetchurl {
    url = "https://github.com/HANDZCZ/nix-tools-steam/releases/download/cpuid_fault_emulation-${finalAttrs.version}/cpuid_fault_emulation.zip";
    hash = "sha256-3MRw+VtYV2m8x335y46K8O5hgJ592RyDyYJpJ3GHDbo=";
  };
  sourceRoot = "./";

  hardeningDisable = [ "pic" "format" ];
  nativeBuildInputs = kernel.moduleBuildDependencies ++ [
    unzip
  ];

  postPatch = ''
    substituteInPlace Makefile \
      --replace-fail '/lib/modules/$(KERNEL)/build' '$(KERNEL_DIR)' \
      --replace-fail '$(LLVM) ' ""
  '';

  buildFlags = [
    "KERNEL=${kernel.modDirVersion}"
  ];

  makeFlags = kernelModuleMakeFlags ++ [
    "KERNELRELEASE=${kernel.modDirVersion}"
    "KERNEL_DIR=${KERNEL_DIR}/build"
    "INSTALL_MOD_PATH=$(out)"
  ];

  installTargets = [ "modules_install" ];
  installFlags = [ "-C" "${KERNEL_DIR}/build" "M=$(PWD)" ];

  meta = {
    description = "CPUID Fault Emulation kernel module";
    platforms = lib.platforms.linux;
  };
})

