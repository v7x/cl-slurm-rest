(in-package #:slurm-wrapper)

;;; Display only. A row alternates literal strings and (integer . spelling)
;;; pairs. Treat patterns, unusual syntax and oversized input as opaque text.
(defun hostlist-row (name)
  (unless (and (<= (length name) 255)
               (every (lambda (c) (or (char<= #\a c #\z) (char<= #\A c #\Z)
                                      (char<= #\0 c #\9) (find c "-_."))) name))
    (return-from hostlist-row (list name)))
  (loop for start = 0 then end
        for pos = (position-if #'digit-char-p name :start start)
        for literal = (subseq name start pos)
        for end = (and pos (or (position-if-not #'digit-char-p name :start pos)
                               (length name)))
        ;; The inventory matcher rejects isolated dot path components.
        when (member literal '("." "..") :test #'string=) return (list name)
        collect literal
        while pos collect (cons (parse-integer name :start pos :end end)
                                (subseq name pos end))))

(defun hostlist-row< (a b)
  (loop for x in a for y in b
        unless (equal x y)
          return (cond ((stringp x) (string< x y))
                       ((= (car x) (car y)) (< (length (cdr x)) (length (cdr y))))
                       (t (< (car x) (car y))))
        finally (return (< (length a) (length b)))))

(defun hostlist-adjacent-p (first last next)
  ;; 09-10 and 9-10 are safe. 09-100 and 9-010 are not.
  (flet ((padded (s) (and (> (length s) 1) (char= (char s 0) #\0))))
    (and (= (1+ (car last)) (car next))
         (if (padded (cdr first))
             (= (length (cdr first)) (length (cdr next)))
             (not (padded (cdr next)))))))

(defun hostlist-ranges (numbers)
  (if (null (cdr numbers)) (cdar numbers)
      (with-output-to-string (out)
        (write-char #\[ out)
        (loop while numbers for first = (pop numbers) for last = first do
          (loop while (and numbers (hostlist-adjacent-p first last (car numbers)))
                do (setf last (pop numbers)))
          (write-string (cdr first) out)
          (unless (eq first last)
            (write-char #\- out)
            (write-string (cdr last) out))
          (when numbers (write-char #\, out)))
        (write-char #\] out))))

(defun hostlist-fold (rows index)
  ;; Fold from right to left. Only rows with identical prefixes AND
  ;; already-folded suffixes may share an axis, proving a full product.
  (let ((groups (make-hash-table :test #'equal)) (ordered nil))
    (dolist (row rows)
      (let ((tail (nthcdr index row)))
        (if tail
            (let ((key (cons (subseq row 0 index) (cadr tail))))
              (unless (gethash key groups) (push key ordered))
              (push (car tail) (gethash key groups)))
            (push row ordered))))
    (loop for key in (nreverse ordered)
          for numbers = (gethash key groups)
          collect (if numbers
                    (let ((prefix (copy-list (car key))))
                        (setf (car (last prefix))
                              (concatenate 'string (car (last prefix))
                                           (hostlist-ranges (nreverse numbers)) (cdr key)))
                        prefix)
                      key))))

(defun collect-hostlist (names)
  "Return one unescaped display string without expanding any input ranges."
  (let* ((sorted (sort (loop for name in names collect (cons name (hostlist-row name)))
                       #'hostlist-row< :key #'cdr))
         (previous nil)
         ;; Keep extra copies literal rather than encode repeated indices.
         (rows (loop for (name . row) in sorted
                     collect (if (equal row previous) (list name) (setf previous row))))
         (literal (format nil "~{~A~^,~}" (mapcar #'car sorted))))
    (loop for i downfrom (- (loop for row in rows maximize (length row)) 2) to 1 by 2
          do (setf rows (hostlist-fold rows i)))
    (let ((compact (format nil "~{~A~^,~}" (mapcar #'car rows))))
      (if (< (length literal) (length compact)) literal compact))))
