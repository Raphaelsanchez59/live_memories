class ArticlesController < ApplicationController
  def index
  end

  def show
    authorize @article
  end

  def new
  end

  def create
  end

  def edit
  end

  def update
  end

  def destroy
  end
end
