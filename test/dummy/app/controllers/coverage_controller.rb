# frozen_string_literal: true

class CoverageController < ApplicationController
  def index
    @rows = CoverageShareDemo.rows
  end

  def show
    CoverageShareDemo.ensure!
    @coverage = CoverageShareDemo.featured
    @press_kit = CoverageShareDemo.press_kit
  end
end
