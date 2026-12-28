//
//  NewRegulaizationController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 04/12/26.
//

import UIKit
import UniformTypeIdentifiers

class NewRegulaizationController: UIViewController {
    
    // MARK: - Outlets
    
    @IBOutlet weak var viewNavigation: CommonNavigationBar!
    @IBOutlet weak var viewNewRegularization: UIView!
    @IBOutlet weak var txtFieldInTime: UITextField!
    @IBOutlet weak var txtFieldOutTime: UITextField!
    @IBOutlet weak var txtViewReason: UITextView!
    @IBOutlet weak var lblReasonError: UILabel!
    @IBOutlet weak var btnCancel: UIButton!
    @IBOutlet weak var btnSubmitTeamLead: UIButton!
    
    @IBOutlet weak var lblExitTimeIn: UILabel!
    @IBOutlet weak var lblExitTimeOut: UILabel!
    
    
    @IBOutlet weak var txtFieldAttendanceDate: UITextField!
    @IBOutlet weak var txtFieldAttendanceType: UITextField!
    
    @IBOutlet weak var btnUpload: UIButton!
    @IBOutlet weak var lblAttachmentName: UILabel!
    
    
    // MARK: - Properties
    
    var viewModel: NewRegularizationViewModelProtocol = NewRegularizationViewModel()
    var onRequestSubmitted: ((NewRegularizationFormData) -> Void)?
    var prefilledAttendanceDateText: String?
    var prefilledCheckInTimeText: String?
    var prefilledCheckOutTimeText: String?
    
    private let inTimePicker = UIDatePicker()
    private let outTimePicker = UIDatePicker()
    private let attendanceTypes = ["Office", "Outdoor", "WorkFromHome"]
    private let attendanceTypeDropdownView = UIView()
    private let tblAttendanceType = UITableView()
    private weak var attendanceTypeChevronLabel: UILabel?
    private var selectedAttendanceDate: Date?
    private var isShowingReasonPlaceholder = true
    private var selectedAttachmentFileName: String?
    private var selectedAttachmentBase64: String?
    private let defaultAttachmentText = "Upload PDF, JPG or PNG"
    
    private lazy var dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "dd MMM yyyy"
        return formatter
    }()
    
    private lazy var timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "hh:mm a"
        return formatter
    }()
    
    // MARK: - Lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupNavigationBar()
        setupStyling()
        setupAttendanceDateInput()
        setupTimeInputs()
        setupAttendanceTypeDropdown()
        setupReasonTextView()
        setupAttachmentUI()
        setupTapToDismiss()
        bindViewModel()
        applyPrefilledAttendanceData()
        viewNavigation.backgroundColor = .clear
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        (tabBarController as? MainTabBarController)?.setTabBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        (tabBarController as? MainTabBarController)?.setTabBarHidden(false, animated: animated)
    }

    func configurePrefill(
        attendanceDateText: String?,
        checkInTimeText: String?,
        checkOutTimeText: String?
    ) {
        prefilledAttendanceDateText = attendanceDateText
        prefilledCheckInTimeText = checkInTimeText
        prefilledCheckOutTimeText = checkOutTimeText
        if isViewLoaded {
            applyPrefilledAttendanceData()
        }
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        btnSubmitTeamLead?.setCornerRadius((btnSubmitTeamLead?.bounds.height ?? 40) / 2)
        btnCancel?.setCornerRadius((btnCancel?.bounds.height ?? 40) / 2)
        btnUpload?.setCornerRadius(8)
    }
    
    // MARK: - Setup
    
    private func setupNavigationBar() {
        if let viewNavigation = viewNavigation {
            viewNavigation.configure(
                title: "New request",
                titleAlignment: .left,
                leftSystemIcon: "chevron.left",
                onLeftTap: { [weak self] in
                    self?.closeScreen()
                }
            )
        } else {
            CommonNavigationBar.attach(
                to: self,
                title: "New request",
                titleAlignment: .left,
                leftSystemIcon: "chevron.left",
                onLeftTap: { [weak self] in
                    self?.closeScreen()
                }
            )
        }
    }
    
    private func setupStyling() {
        viewNewRegularization?.setCornerRadius(16)
        viewNewRegularization?.setBorder(width: 1, color: AppColors.border)
        
        [txtFieldAttendanceDate, txtFieldInTime, txtFieldOutTime, txtFieldAttendanceType].forEach { textField in
            textField?.borderStyle = .none
            textField?.backgroundColor = AppColors.background
            textField?.textColor = AppColors.textPrimary
            textField?.font = AppFonts.subheadline
            textField?.setCornerRadius(12)
            textField?.setBorder(width: 1, color: AppColors.border)
            textField?.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
            textField?.leftViewMode = .always
        }
        
        lblExitTimeIn.setCornerRadius(12)
        lblExitTimeOut.setCornerRadius(12)
        lblExitTimeIn.setBorder(width: 1, color: AppColors.border)
        lblExitTimeOut.setBorder(width: 1, color: AppColors.border)

        
        txtViewReason?.backgroundColor = AppColors.background
        txtViewReason?.setCornerRadius(12)
        txtViewReason?.setBorder(width: 1, color: AppColors.border)
        txtViewReason?.textContainerInset = UIEdgeInsets(top: 12, left: 8, bottom: 12, right: 8)
    }
    
    private func setupAttendanceDateInput() {
        guard let txtFieldAttendanceDate = txtFieldAttendanceDate else { return }
        txtFieldAttendanceDate.placeholder = "Select date"
        txtFieldAttendanceDate.delegate = self
        txtFieldAttendanceDate.tintColor = .clear
        
        let button = UIButton(type: .system)
        if #available(iOS 13.0, *) {
            let config = UIImage.SymbolConfiguration(pointSize: 15, weight: .medium)
            button.setImage(UIImage(systemName: "calendar", withConfiguration: config), for: .normal)
        } else {
            button.setTitle("📅", for: .normal)
        }
        button.tintColor = AppColors.royalBlue
        button.frame = CGRect(x: 0, y: 0, width: 34, height: 24)
        button.addTarget(self, action: #selector(didTapAttendanceDateField), for: .touchUpInside)
        
        let container = UIView(frame: CGRect(x: 0, y: 0, width: 38, height: 24))
        button.center = CGPoint(x: 17, y: 12)
        container.addSubview(button)
        
        txtFieldAttendanceDate.rightView = container
        txtFieldAttendanceDate.rightViewMode = .always
    }
    
    private func setupTimeInputs() {
        configureTimePicker(inTimePicker, for: txtFieldInTime, defaultTime: viewModel.defaultInTime, action: #selector(handleInTimeChanged))
        configureTimePicker(outTimePicker, for: txtFieldOutTime, defaultTime: viewModel.defaultOutTime, action: #selector(handleOutTimeChanged))
    }
    
    private func configureTimePicker(_ picker: UIDatePicker, for textField: UITextField?, defaultTime: String, action: Selector) {
        picker.datePickerMode = .time
        picker.preferredDatePickerStyle = .wheels
        picker.locale = Locale(identifier: "en_US")
        if let date = timeFormatter.date(from: defaultTime) {
            picker.date = date
        }
        picker.addTarget(self, action: action, for: .valueChanged)
        
        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let flexSpace = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let doneButton = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(handleDoneTapped))
        toolbar.items = [flexSpace, doneButton]
        
        textField?.inputView = picker
        textField?.inputAccessoryView = toolbar
        textField?.text = defaultTime
    }
    
    private func setupAttendanceTypeDropdown() {
        guard let txtFieldAttendanceType = txtFieldAttendanceType else { return }
        txtFieldAttendanceType.text = viewModel.defaultAttendanceType
        txtFieldAttendanceType.placeholder = "Select attendance type"
        txtFieldAttendanceType.delegate = self
        txtFieldAttendanceType.tintColor = .clear
        
        let container = UIView(frame: CGRect(x: 0, y: 0, width: 34, height: 24))
        container.isUserInteractionEnabled = false
        let chevronLabel = UILabel(frame: CGRect(x: 0, y: 0, width: 22, height: 20))
        chevronLabel.text = "⌄"
        chevronLabel.font = UIFont.systemFont(ofSize: 18, weight: .bold)
        chevronLabel.textColor = AppColors.textSecondary
        chevronLabel.textAlignment = .center
        container.addSubview(chevronLabel)
        attendanceTypeChevronLabel = chevronLabel
        txtFieldAttendanceType.rightView = container
        txtFieldAttendanceType.rightViewMode = .always
        
        attendanceTypeDropdownView.isHidden = true
        attendanceTypeDropdownView.backgroundColor = AppColors.surface
        attendanceTypeDropdownView.layer.cornerRadius = 12
        attendanceTypeDropdownView.layer.borderWidth = 1
        attendanceTypeDropdownView.layer.borderColor = AppColors.border.cgColor
        attendanceTypeDropdownView.layer.shadowColor = UIColor.black.cgColor
        attendanceTypeDropdownView.layer.shadowOpacity = 0.08
        attendanceTypeDropdownView.layer.shadowOffset = CGSize(width: 0, height: 4)
        attendanceTypeDropdownView.layer.shadowRadius = 8
        attendanceTypeDropdownView.clipsToBounds = false
        attendanceTypeDropdownView.translatesAutoresizingMaskIntoConstraints = false
        
        tblAttendanceType.delegate = self
        tblAttendanceType.dataSource = self
        tblAttendanceType.register(UITableViewCell.self, forCellReuseIdentifier: "AttendanceTypeCell")
        tblAttendanceType.layer.cornerRadius = 12
        tblAttendanceType.clipsToBounds = true
        tblAttendanceType.backgroundColor = .clear
        tblAttendanceType.separatorColor = AppColors.border
        tblAttendanceType.separatorInset = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        tblAttendanceType.rowHeight = 40
        tblAttendanceType.isScrollEnabled = false
        tblAttendanceType.tableFooterView = UIView()
        tblAttendanceType.translatesAutoresizingMaskIntoConstraints = false
        
        attendanceTypeDropdownView.addSubview(tblAttendanceType)
        view.addSubview(attendanceTypeDropdownView)
        
        NSLayoutConstraint.activate([
            tblAttendanceType.topAnchor.constraint(equalTo: attendanceTypeDropdownView.topAnchor),
            tblAttendanceType.leadingAnchor.constraint(equalTo: attendanceTypeDropdownView.leadingAnchor),
            tblAttendanceType.trailingAnchor.constraint(equalTo: attendanceTypeDropdownView.trailingAnchor),
            tblAttendanceType.bottomAnchor.constraint(equalTo: attendanceTypeDropdownView.bottomAnchor),
            
            attendanceTypeDropdownView.topAnchor.constraint(equalTo: txtFieldAttendanceType.bottomAnchor, constant: 4),
            attendanceTypeDropdownView.leadingAnchor.constraint(equalTo: txtFieldAttendanceType.leadingAnchor),
            attendanceTypeDropdownView.trailingAnchor.constraint(equalTo: txtFieldAttendanceType.trailingAnchor),
            attendanceTypeDropdownView.heightAnchor.constraint(equalToConstant: CGFloat(attendanceTypes.count) * 40)
        ])
    }
    
    private func setupTapToDismiss() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleBackgroundTap))
        tapGesture.cancelsTouchesInView = false
        tapGesture.delegate = self
        view.addGestureRecognizer(tapGesture)
    }
    
    private func setupReasonTextView() {
        txtViewReason?.delegate = self
        showReasonPlaceholder()
    }
    
    private func setupAttachmentUI() {
        lblAttachmentName?.text = defaultAttachmentText
        lblAttachmentName?.textColor = AppColors.textSecondary
        lblAttachmentName?.lineBreakMode = .byTruncatingMiddle
        lblAttachmentName?.isUserInteractionEnabled = true
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleAttachmentLabelTapped))
        lblAttachmentName?.addGestureRecognizer(tapGesture)
    }
    
    private func bindViewModel() {
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            self.btnSubmitTeamLead?.isEnabled = !isLoading
            self.btnSubmitTeamLead?.alpha = isLoading ? 0.6 : 1.0
            self.btnCancel?.isEnabled = !isLoading
            self.btnUpload?.isEnabled = !isLoading
            if isLoading {
                self.showLoadingHUD(message: self.viewModel.loadingMessage)
            } else {
                self.hideLoadingHUD()
            }
        }

        viewModel.onValidationErrorChanged = { [weak self] errorMessage in
            guard let self = self else { return }
            let hasError = errorMessage != nil
            self.lblReasonError?.text = errorMessage
            self.lblReasonError?.isHidden = !hasError
            self.txtViewReason?.setBorder(
                width: 1,
                color: hasError ? AppColors.borderError : AppColors.border
            )
        }
        
        viewModel.onSubmitSuccess = { [weak self] formData, message in
            guard let self = self else { return }
            self.showAlert(title: "Regularization Submitted", message: message) { [weak self] in
                self?.onRequestSubmitted?(formData)
                self?.closeScreen()
            }
        }
        viewModel.onErrorOccurred = { [weak self] title, message, requiresReauthentication in
            guard let self = self else { return }
            self.showAlert(title: title, message: message) { [weak self] in
                if requiresReauthentication {
                    self?.navigateToLogin()
                }
            }
        }
        viewModel.onCancelRequested = { [weak self] in
            self?.closeScreen()
        }
    }

    private func navigateToLogin() {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = targetStoryboard.instantiateViewController(withIdentifier: "LoginController") as? LoginController else { return }
        let navController = UINavigationController(rootViewController: loginVC)
        navController.setNavigationBarHidden(true, animated: false)
        setRootViewController(navController)
    }
    
    // MARK: - Helpers

    private func applyPrefilledAttendanceData() {
        if let rawDate = prefilledAttendanceDateText?.trimmingCharacters(in: .whitespacesAndNewlines),
           !rawDate.isEmpty {
            txtFieldAttendanceDate?.text = rawDate
            if let parsedDate = dateFormatter.date(from: rawDate) {
                selectedAttendanceDate = parsedDate
                viewModel.updateAttendanceDate(parsedDate, displayText: rawDate)
            } else {
                viewModel.updateAttendanceDate(selectedAttendanceDate, displayText: rawDate)
            }
        }

        if let rawInTime = prefilledCheckInTimeText?.trimmingCharacters(in: .whitespacesAndNewlines) {
            lblExitTimeIn?.text = rawInTime.isEmpty ? "--:--" : rawInTime
        }

        if let rawOutTime = prefilledCheckOutTimeText?.trimmingCharacters(in: .whitespacesAndNewlines) {
            lblExitTimeOut?.text = rawOutTime.isEmpty ? "--:--" : rawOutTime
        }
    }
    
    private func showReasonPlaceholder() {
        isShowingReasonPlaceholder = true
        txtViewReason?.text = viewModel.reasonPlaceholder
        txtViewReason?.textColor = AppColors.textPlaceholder
    }
    
    private func openAttendanceDatePicker() {
        view.endEditing(true)
        hideAttendanceTypeDropdown()
        CommonCalendarPickerController.present(
            from: self,
            title: "Attendance Date",
            initialDate: selectedAttendanceDate ?? Date()
        ) { [weak self] date in
            guard let self = self else { return }
            self.selectedAttendanceDate = date
            let formatted = self.dateFormatter.string(from: date)
            self.txtFieldAttendanceDate?.text = formatted
            self.viewModel.updateAttendanceDate(date, displayText: formatted)
        }
    }
    
    private func toggleAttendanceTypeDropdown() {
        if attendanceTypeDropdownView.isHidden {
            showAttendanceTypeDropdown()
        } else {
            hideAttendanceTypeDropdown()
        }
    }
    
    private func showAttendanceTypeDropdown() {
        view.endEditing(true)
        view.bringSubviewToFront(attendanceTypeDropdownView)
        tblAttendanceType.reloadData()
        attendanceTypeDropdownView.isHidden = false
        UIView.animate(withDuration: 0.2) {
            self.attendanceTypeChevronLabel?.transform = CGAffineTransform(rotationAngle: .pi)
        }
    }
    
    private func hideAttendanceTypeDropdown() {
        guard !attendanceTypeDropdownView.isHidden else { return }
        attendanceTypeDropdownView.isHidden = true
        UIView.animate(withDuration: 0.2) {
            self.attendanceTypeChevronLabel?.transform = .identity
        }
    }
    
    private func closeScreen() {
        if let navigationController = navigationController, navigationController.viewControllers.count > 1 {
            navigationController.popViewController(animated: true)
        } else {
            dismiss(animated: true)
        }
    }
    
    // MARK: - Actions
    
    @objc private func didTapAttendanceDateField() {
        openAttendanceDatePicker()
    }
    
    @objc private func handleBackgroundTap() {
        view.endEditing(true)
        hideAttendanceTypeDropdown()
    }
    
    @objc private func handleInTimeChanged() {
        let formatted = timeFormatter.string(from: inTimePicker.date)
        txtFieldInTime?.text = formatted
        viewModel.updateInTime(inTimePicker.date, displayText: formatted)
    }
    
    @objc private func handleOutTimeChanged() {
        let formatted = timeFormatter.string(from: outTimePicker.date)
        txtFieldOutTime?.text = formatted
        viewModel.updateOutTime(outTimePicker.date, displayText: formatted)
    }
    
    @objc private func handleDoneTapped() {
        view.endEditing(true)
    }
    
    @IBAction func btnSubmitAction(_ sender: Any) {
        view.endEditing(true)
        hideAttendanceTypeDropdown()
        viewModel.updateAttendanceDate(selectedAttendanceDate, displayText: txtFieldAttendanceDate?.text ?? "")
        viewModel.updateInTime(inTimePicker.date, displayText: txtFieldInTime?.text ?? "")
        viewModel.updateOutTime(outTimePicker.date, displayText: txtFieldOutTime?.text ?? "")
        viewModel.updateAttendanceType(txtFieldAttendanceType?.text ?? "")
        viewModel.updateReason(isShowingReasonPlaceholder ? "" : (txtViewReason?.text ?? ""))
        viewModel.updateAttachment(fileName: selectedAttachmentFileName, base64: selectedAttachmentBase64)
        viewModel.submit()
    }
    
    @IBAction func btnCancelAction(_ sender: Any) {
        view.endEditing(true)
        viewModel.cancel()
    }
    private func presentDocumentPicker() {
        let documentPicker: UIDocumentPickerViewController
        if #available(iOS 14.0, *) {
            let supportedTypes: [UTType] = [.pdf, .png, .jpeg, .image]
            documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: supportedTypes, asCopy: true)
        } else {
            documentPicker = UIDocumentPickerViewController(documentTypes: ["public.image", "com.adobe.pdf"], in: .import)
        }
        documentPicker.delegate = self
        documentPicker.allowsMultipleSelection = false
        present(documentPicker, animated: true)
    }
    
    @objc private func handleAttachmentLabelTapped() {
        btnUploadAction(btnUpload as Any)
    }
    
    @IBAction func btnUploadAction(_ sender: Any) {
        view.endEditing(true)
        presentDocumentPicker()
    }
}

// MARK: - UIDocumentPickerDelegate

extension NewRegulaizationController: UIDocumentPickerDelegate {
    
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let selectedUrl = urls.first else { return }
        let fileName = selectedUrl.lastPathComponent
        
        FileBase64Helper.base64StringAsync(from: selectedUrl) { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success(let base64String):
                self.selectedAttachmentFileName = fileName
                self.selectedAttachmentBase64 = base64String
                self.viewModel.updateAttachment(fileName: fileName, base64: base64String)
                self.lblAttachmentName?.text = fileName
                self.lblAttachmentName?.textColor = AppColors.royalBlue
                
            case .failure(let error):
                self.selectedAttachmentFileName = nil
                self.selectedAttachmentBase64 = nil
                self.viewModel.updateAttachment(fileName: nil, base64: nil)
                self.lblAttachmentName?.text = self.defaultAttachmentText
                self.lblAttachmentName?.textColor = AppColors.textSecondary
                self.showAlert(title: "Attachment Error", message: error.localizedDescription)
            }
        }
    }
    
    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        // Keep existing attachment if already selected
    }
}

// MARK: - UITextViewDelegate

extension NewRegulaizationController: UITextViewDelegate {
    
    func textViewDidBeginEditing(_ textView: UITextView) {
        hideAttendanceTypeDropdown()
        if isShowingReasonPlaceholder {
            isShowingReasonPlaceholder = false
            textView.text = ""
            textView.textColor = AppColors.textPrimary
        }
    }
    
    func textViewDidChange(_ textView: UITextView) {
        if !isShowingReasonPlaceholder {
            viewModel.updateReason(textView.text)
        }
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        let trimmed = textView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            showReasonPlaceholder()
            viewModel.updateReason("")
        }
    }
}

// MARK: - UITextFieldDelegate

extension NewRegulaizationController: UITextFieldDelegate {
    
    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        if textField == txtFieldAttendanceDate {
            openAttendanceDatePicker()
            return false
        } else if textField == txtFieldAttendanceType {
            toggleAttendanceTypeDropdown()
            return false
        }
        hideAttendanceTypeDropdown()
        return true
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension NewRegulaizationController: UITableViewDataSource, UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return attendanceTypes.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "AttendanceTypeCell", for: indexPath)
        let option = attendanceTypes[indexPath.row]
        let isSelected = (option == txtFieldAttendanceType?.text)
        
        cell.textLabel?.text = option
        cell.textLabel?.font = AppFonts.custom(isSelected ? .semiBold : .regular, size: 14)
        cell.textLabel?.textColor = isSelected ? AppColors.royalBlue : AppColors.textPrimary
        cell.backgroundColor = .clear
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let selected = attendanceTypes[indexPath.row]
        txtFieldAttendanceType?.text = selected
        viewModel.updateAttendanceType(selected)
        hideAttendanceTypeDropdown()
    }
}

// MARK: - UIGestureRecognizerDelegate

extension NewRegulaizationController: UIGestureRecognizerDelegate {
    
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if let touchedView = touch.view,
           touchedView.isDescendant(of: attendanceTypeDropdownView) ||
           (txtFieldAttendanceType != nil && touchedView.isDescendant(of: txtFieldAttendanceType)) {
            return false
        }
        return true
    }
}
