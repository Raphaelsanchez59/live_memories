# Meta tags of the layout (<title>, description, Open Graph, Twitter):
# a page sets its own values with content_for, otherwise the defaults of config/meta.yml are used.
module MetaTagsHelper
  # Same key as the <title> already used by the views (content_for :title, "Connexion")
  def meta_title
    content_for?(:title) ? content_for(:title) : DEFAULT_META["meta_title"]
  end

  def meta_description
    content_for?(:meta_description) ? content_for(:meta_description) : DEFAULT_META["meta_description"]
  end

  # Social networks need an absolute URL: image_url adds the host, unless it is already a full URL (Cloudinary)
  def meta_image
    image = content_for?(:meta_image) ? content_for(:meta_image) : DEFAULT_META["meta_image"]
    image.start_with?("http") ? image : image_url(image)
  end
end
