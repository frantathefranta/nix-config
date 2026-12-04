{ lib, ... }:

{
  options.services.ai = {
    personalModel = lib.mkOption {
      type = lib.types.str;
      default = "openai-codex/gpt-6.2-sol";
      description = "Provider-qualified Pi model for personal projects.";
    };

    workModel = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = "openwebui/qwen3.8-27b-fp8";
      description = "Provider-qualified Pi model for work projects, or null to disable it.";
    };
  };
}
