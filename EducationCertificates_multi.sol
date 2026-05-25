// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

/// Allows for creation, updating, revoking, and viewing of 
/// a students tertiary certificate credentials.
contract credentialContract {

    // Users
    address private university;
    address private student;
    mapping(address => bool) private employers;

    // Verifications
    struct verificationData {
        uint256 dateTime;
        address user;
        bool valid;
    }
    verificationData[] private verificationRecord;

    // changed: one student can now have multiple certificates
    struct Certificate {
        string certificateName;
        bool validity;
        bool exists;
    }

    // added: stores multiple certificates for the same student
    Certificate[] private certificates;

    // changed: added certificateIndex so Remix logs show which certificate was affected
    event CertificateIssued(
        uint256 indexed certificateIndex,
        address indexed university,
        address indexed student,
        string certificateName
    );

    // changed: added certificateIndex
    event CertificateRevoked(
        uint256 indexed certificateIndex,
        address indexed university,
        address indexed student
    );

    // changed: added certificateIndex
    event CertificateUpdated(
        uint256 indexed certificateIndex,
        address indexed university,
        string certificateName
    );

    event AccessGranted(address indexed student, address indexed employer);
    event AccessRevoked(address indexed student, address indexed employer);

    constructor(address _student) {
        university = msg.sender;
        student = _student;
    }

    modifier isUniversity {
        require(msg.sender == university, "Only university can do this");
        _;
    }

    modifier isStudent {
        require(msg.sender == student, "Only student can do this");
        _;
    }

    // changed: clearer name than isValid because this checks access permission, not certificate status
    modifier canView {
        require(
            msg.sender == university ||
            msg.sender == student ||
            employers[msg.sender] == true,
            "You do not have permission to view this certificate"
        );
        _;
    }

    // added: useful for checking the university address in Remix
    function getUniversity() public view returns (address) {
        return university;
    }

    // added: useful for checking the student address in Remix
    function getStudent() public view returns (address) {
        return student;
    }

    // changed: instead of replacing the old certificate, this now adds a new certificate
    function issueCertificate(
        address _student,
        string memory _certificateName
    ) public isUniversity {
        require(_student != address(0), "Invalid student address");
        require(_student == student, "This contract is for the preset student only");

        certificates.push(Certificate(_certificateName, true, true));

        uint256 newIndex = certificates.length - 1;

        emit CertificateIssued(newIndex, university, student, _certificateName);
    }

    // added: number of certificates stored for this student
    function getCertificateCount() public view returns (uint256) {
        return certificates.length;
    }

    // added: update one certificate by index
    function updateCertificateByIndex(
        uint256 index,
        string memory _certificateName
    ) public isUniversity {
        require(index < certificates.length, "Invalid certificate index");
        require(certificates[index].exists == true, "Certificate does not exist");

        certificates[index].certificateName = _certificateName;

        emit CertificateUpdated(index, university, _certificateName);
    }

    // kept for compatibility with older front-end style: updates the latest certificate
    function updateCredentialStatus(string memory _certificateName) public isUniversity {
        require(certificates.length > 0, "No certificate found");

        uint256 latestIndex = certificates.length - 1;
        certificates[latestIndex].certificateName = _certificateName;

        emit CertificateUpdated(latestIndex, university, _certificateName);
    }

    // added: revoke one certificate by index
    function revokeCertificateByIndex(uint256 index) public isUniversity {
        require(index < certificates.length, "Invalid certificate index");
        require(certificates[index].exists == true, "Certificate does not exist");

        certificates[index].validity = false;

        emit CertificateRevoked(index, university, student);
    }

    // changed: kept old function name, but it now revokes the latest certificate
    function revokeCredential() public isUniversity {
        require(certificates.length > 0, "No certificate found");

        uint256 latestIndex = certificates.length - 1;
        certificates[latestIndex].validity = false;

        emit CertificateRevoked(latestIndex, university, student);
    }

    function setEmployer(bool _delete, address employer) public isStudent {
        require(employer != address(0), "Invalid employer address");

        if (_delete == true) {
            employers[employer] = false;
            emit AccessRevoked(msg.sender, employer);
        } else {
            // changed: use = assignment, not == comparison
            employers[employer] = true;
            emit AccessGranted(msg.sender, employer);
        }
    }

    // added: check if an employer currently has access
    function hasEmployerAccess(address employer) public view returns (bool) {
        return employers[employer];
    }

    // changed: requires access permission and checks all certificates
    function verifyStudentCertificate(address _student)
        public
        view
        canView
        returns (
            bool issuedByUniversity,
            bool isValidCertificate,
            string memory currentCertificateName
        )
    {
        bool issued = student == _student && student != address(0);
        bool hasValidCertificate = false;
        string memory latestCertificateName = "";

        if (issued == true && certificates.length > 0) {
            latestCertificateName = certificates[certificates.length - 1].certificateName;

            for (uint256 i = 0; i < certificates.length; i++) {
                if (certificates[i].validity == true) {
                    hasValidCertificate = true;
                }
            }
        }

        return (
            issued,
            hasValidCertificate,
            latestCertificateName
        );
    }

    // changed: view the latest certificate, kept for compatibility
    function viewCredential()
        public
        view
        canView
        returns (
            bool,
            string memory,
            address,
            address
        )
    {
        require(certificates.length > 0, "No certificate found");

        Certificate memory latestCertificate = certificates[certificates.length - 1];

        return (
            latestCertificate.validity,
            latestCertificate.certificateName,
            university,
            student
        );
    }

    // added: view a specific certificate by index
    function viewCertificateByIndex(uint256 index)
        public
        view
        canView
        returns (
            uint256,
            bool,
            string memory,
            address,
            address
        )
    {
        require(index < certificates.length, "Invalid certificate index");
        require(certificates[index].exists == true, "Certificate does not exist");

        Certificate memory cert = certificates[index];

        return (
            index,
            cert.validity,
            cert.certificateName,
            university,
            student
        );
    }

    function setVerification(bool valid) public canView {
        verificationRecord.push(verificationData(block.timestamp, msg.sender, valid));
    }

    // added: read verification record count
    function getVerificationRecordCount() public view returns (uint256) {
        return verificationRecord.length;
    }

    // added: read verification record by index
    function getVerificationRecord(uint256 index)
        public
        view
        returns (
            uint256 dateTime,
            address user,
            bool valid
        )
    {
        require(index < verificationRecord.length, "Invalid index");

        verificationData memory record = verificationRecord[index];

        return (
            record.dateTime,
            record.user,
            record.valid
        );
    }
}

/// Allows Students to control access to their credentials 
/// & Employers to verify credential records.
contract VerificationAndAccess {

    // Grant access to a given employer
    function grantAccess(address _address, address employer) public {
        credentialContract certificate = credentialContract(_address);
        certificate.setEmployer(false, employer);
    }

    // Revoke access to a given employer
    function revokeAccess(address _address, address employer) public {
        credentialContract certificate = credentialContract(_address);
        certificate.setEmployer(true, employer);
    }

    // Verifies any given credentials & returns validity
    function verifyCredentials(address _address) public returns (bool) {
        credentialContract certificate = credentialContract(_address);

        // viewCredential returns latest certificate information
        (bool validity, , , ) = certificate.viewCredential();

        recordVerificationEvent(_address, validity);
        return validity;
    }

    // Records the verification event to the contract 
    function recordVerificationEvent(address _address, bool valid) internal {
        credentialContract certificate = credentialContract(_address);
        certificate.setVerification(valid);
    }
}
