# Loaded once at boot: restart the server after editing config/meta.yml
DEFAULT_META = YAML.load_file(Rails.root.join("config/meta.yml"))
