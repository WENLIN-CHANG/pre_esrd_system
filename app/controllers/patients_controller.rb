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
    if @patient.destroy
      redirect_to patients_path, notice: "病人資料已成功刪除。"
    else
      redirect_to patients_path, alert: "無法刪除此病人：#{@patient.errors.full_messages.join(', ')}"
    end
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

            csv << [
              patient.name,
              patient.medical_record_number,
              latest&.enrollment_date&.strftime("%Y-%m-%d") || "無",
              latest ? (latest.annual? ? "年度" : "複診") : "無",
              suggested == :annual ? "年度" : "複診"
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
    params.require(:patient).permit(:name, :medical_record_number)
  end
end
