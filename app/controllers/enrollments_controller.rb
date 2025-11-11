# encoding: UTF-8
class EnrollmentsController < ApplicationController
  before_action :set_patient
  before_action :set_enrollment, only: [:destroy]

  def new
    @enrollment = @patient.enrollments.build
    @suggested_type = @patient.suggested_next_enrollment_type
  end

  def create
    @enrollment = @patient.enrollments.build(enrollment_params)

    if @enrollment.save
      redirect_to patients_path, notice: "收案記錄已成功建立。"
    else
      @suggested_type = @patient.suggested_next_enrollment_type
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    @enrollment.destroy

    respond_to do |format|
      format.html { redirect_to patients_path, notice: "收案記錄已成功刪除。" }
      format.json { head :no_content }
    end
  end

  private

  def set_patient
    @patient = Patient.find(params[:patient_id])
  end

  def set_enrollment
    @enrollment = @patient.enrollments.find(params[:id])
  end

  def enrollment_params
    params.require(:enrollment).permit(:enrollment_date, :enrollment_type)
  end
end
