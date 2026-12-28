{ lib, ... }:

{
  options.services.ai = {
    personalModel = lib.mkOption {
      type = lib.types.str;
      default = "openrouter/~deepseek/deepseek-v4-flash-latest";
      description = "Provider-qualified Pi model for personal projects.";
    };

    workModel = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = "openwebui/qwen35-122b-fp8";
      description = "Provider-qualified Pi model for work projects, or null to disable it.";
    };

    availableModels = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "openwebui/qwen3.8-27b-fp8"
        "openwebui/qwen35-122b-fp8"
        "openrouter/~deepseek/deepseek-v4-flash-latest"
      ];
      description = "List of available provider-qualified models for runtime selection.";
    };
  };
}
