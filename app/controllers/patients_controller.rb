# encoding: UTF-8
require 'csv'

class PatientsController < ApplicationController
  before_action :set_patient, only: [:edit, :update, :destroy]

  def index
    @patients = Patient.search(params[:query]).includes(:enrollments).order(created_at: :desc)
  end

  def new
    @patient = Patient.new
  end

  def create
    @patient = Patient.new(patient_params)

    if @patient.save
      redirect_to patients_path, notice: "病人資料已成功建立。"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @patient.update(patient_params)
      redirect_to patients_path, notice: "病人資料已成功更新。"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @patient.destroy
    redirect_to patients_path, notice: "病人資料已成功刪除。"
  end

  def export
    @patients = Patient.includes(:enrollments).order(:name)

    respond_to do |format|
      format.csv do
        csv_data = CSV.generate(headers: true) do |csv|
          csv << ["姓名", "病歷號", "最新收案日期", "最新收案類型", "建議下次收案類型"]

          @patients.each do |patient|
            latest = patient.latest_enrollment
            suggested = patient.suggested_next_enrollment_type

            latest_type_text = if latest
              case latest.enrollment_type
              when "initial"
                "新收案"
              when "annual"
                "年度"
              when "followup"
                "複診"
              end
            else
              "無"
            end

            suggested_text = case suggested
            when :initial
              "新收案"
            when :annual
              "年度"
            when :followup
              "複診"
            else
              "太早"
            end

            csv << [
              patient.name,
              patient.medical_record_number,
              latest&.enrollment_date&.strftime("%Y-%m-%d") || "無",
              latest_type_text,
              suggested_text
            ]
          end
        end

        send_data csv_data, filename: "pre_esrd_patients_#{Date.today}.csv", type: 'text/csv'
      end
    end
  end

  private

  def set_patient
    @patient = Patient.find(params[:id])
  end

  def patient_params
    params.require(:patient).permit(:name, :medical_record_number, :national_id, :birth_date_roc)
  end
end
