class ArticlesController < ApplicationController
  skip_before_action :authenticate_user!, only: %i[index show]
  before_action :set_article, only: %i[show edit update destroy]

  def index
    @articles = policy_scope(Article).includes(user: { avatar_attachment: :blob })
  end

  def show
    authorize @article
  end

  def new
    @article = Article.new
    authorize @article
  end

  def create
    @article = Article.new(article_params)
    @article.user = current_user
    authorize @article
    publish_now_if_asked

    if @article.save
      redirect_to @article, notice: "Article enregistré."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize @article
  end

  def update
    authorize @article
    @article.assign_attributes(article_params)
    publish_now_if_asked

    if @article.save
      redirect_to @article, notice: "Article mis à jour."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize @article
    @article.destroy
    redirect_to articles_path, notice: "Article supprimé.", status: :see_other
  end

  private

  def set_article
    @article = Article.find_by!(slug: params[:id])
  end

  def article_params
    params.require(:article).permit(:title, :content, :published_at, :meta_description, :slug, :cover)
  end

  def publish_now_if_asked
    @article.published_at = Time.current if params[:publish]
  end
end
