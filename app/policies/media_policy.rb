class MediaPolicy < ApplicationPolicy
  def index?
    true
  end

  def show?
    true
  end

  def create?
    true
  end

  def update?
    record.user == user
  end

  def destroy?
    record.user == user
  end
  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.all
    end
  end

end
